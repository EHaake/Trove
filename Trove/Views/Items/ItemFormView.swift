import SwiftData
import SwiftUI

/// Add or edit an owned item (`025` plan §14 D8).
///
/// The four required fields lead, after the photos of an item being edited;
/// everything optional sits behind "More details". The spec's quick-add bar is
/// the reason — this screen gets used constantly and shouldn't march the user
/// through fields they don't have to hand.
struct ItemFormView: View {
    @State private var viewModel: ItemFormViewModel
    @State private var showsDatePicker = false
    @State private var scroll = HeaderScroll()
    @FocusState private var isTypingNotes: Bool
    @FocusState private var isTypingConditionNotes: Bool
    /// What the item was called when the form opened.
    private let savedName: String?

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss
    @Environment(\.storageMode) private var storageMode
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameter saveContext: the view model's, for a test whose store refuses.
    init(
        modelContext: ModelContext, editing item: Item? = nil,
        saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) {
        _viewModel = State(initialValue: ItemFormViewModel(modelContext: modelContext, editing: item, saveContext: saveContext))
        savedName = item?.name
    }

    private var title: String { viewModel.isEditing ? "Edit item" : "Add item" }

    /// At the accessibility sizes only the button is pinned. The header and the
    /// sentence about saving scroll with the form.
    private var isLargest: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        VStack(spacing: 0) {
            if !isLargest {
                header
            }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        if isLargest {
                            header
                        }
                        fields
                            // Not around the photo sheet, whose search field stands alone.
                            .environment(\.fieldArrangement, .beside)
                            .padding(EdgeInsets(
                                top: 4, leading: theme.metrics.gutter, bottom: 8, trailing: theme.metrics.gutter
                            ))
                        // For a refused field it stands under that instead.
                        if isLargest, viewModel.refusal?.first == nil {
                            caption.padding(.top, 24).id(FieldRefusal.sentenceID)
                        }
                    }
                }
                .keepsNotesInView()
                .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, distance in
                    scroll.distance = distance
                }
                .onChange(of: viewModel.refusal) { _, refusal in
                    guard let refusal else { return }
                    withAnimation(theme.metrics.motion(reduceMotion: reduceMotion)) {
                        if isLargest {
                            proxy.scrollTo(FieldRefusal.sentenceID, anchor: .bottom)
                        } else if let first = refusal.first {
                            proxy.scrollTo(first)
                        }
                    }
                }
            }
            saveBar
        }
        .background(theme.colors.raise, ignoresSafeAreaEdges: .all)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .onAppear(perform: viewModel.loadCategorySuggestions)
        // 005 (plan §6): the stock-photo sheet, two phases — the one-time
        // notice in front of the picker, or the picker itself. Mirrors the
        // detail screen's `photoSheet`; the form has no `load()` to run on
        // dismiss, so `onDismiss` is omitted.
        .sheet(isPresented: $viewModel.isFindingPhoto) {
            photoSheet
        }
    }

    /// The stock-photo sheet's two phases (plan §6): the one-time notice, or
    /// the picker. Branching the content rather than swapping presentations
    /// means no binding is written mid-flight; swipe-down over the notice is
    /// Not now by construction, since only `continuePhotoNotice()` acknowledges.
    private var photoSheet: some View {
        Group {
            switch viewModel.photoSheetStep {
            case .notice:
                PhotoNoticeView(
                    continueAction: viewModel.continuePhotoNotice,
                    declineAction: viewModel.declinePhotoNotice
                )
            case .pick:
                PhotoPickerSheetView(
                    viewModel: viewModel.makePhotoFetchViewModel(),
                    store: { viewModel.store($0) },
                    cancel: { viewModel.isFindingPhoto = false }
                )
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Header and photos

    private var header: some View {
        ItemFormHeader(title: title, name: savedName, scroll: scroll) { dismiss() }
    }

    /// The strip of tiles, and Find a photo… right under it while there is no
    /// photo of the person's own (`005` plan §6).
    private func photos(label: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            PhotoPickerField(
                label: label,
                photos: $viewModel.photos,
                drawing: .matching(categoryPath: viewModel.categoryPath, name: viewModel.name)
            )
            if viewModel.canFindPhoto {
                Button(StockPhotoCopy.findAPhoto, action: viewModel.findPhoto)
                    .buttonStyle(TroveButtonStyle(.text))
                    .accessibilityIdentifier("stockphoto.find")
            }
        }
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 0) {
            // A new item keeps them under More details, so that adding stays quick.
            if viewModel.isEditing {
                photos(label: nil).padding(.top, 16)
            }
            nameField
            CategoryPickerField(
                suggestions: viewModel.categorySuggestions,
                categoryPath: $viewModel.categoryPath,
                isInvalid: viewModel.validationErrors.contains(.categoryMissing)
            )
            .refusable(refusal(of: .category), id: ItemFormViewModel.Field.category)
            priceField
            dateField
            keepField.padding(.top, Self.sectionGap)
            moreDetails.padding(.top, Self.sectionGap)
        }
    }

    /// Above a label that stands over its field.
    private static let sectionGap: CGFloat = 24

    // MARK: - Required fields

    private var nameField: some View {
        LabelledField("Name") {
            plainTextField(
                "Leica M6", label: "Name", text: $viewModel.name,
                isInvalid: viewModel.validationErrors.contains(.nameMissing)
            )
        }
        .refusable(refusal(of: .name), id: ItemFormViewModel.Field.name)
    }

    private var priceField: some View {
        LabelledField("Price paid") {
            MoneyField(
                label: "Price paid", entry: $viewModel.priceEntry, currencyCode: viewModel.currencyCode,
                isInvalid: !viewModel.validationErrors.isDisjoint(with: [.priceMissing, .priceNegative, .priceUnreadable])
            )
        }
        .refusable(refusal(of: .price), id: ItemFormViewModel.Field.price)
    }

    /// A plain button on the same line as every other field, with the
    /// real picker in a popover behind it. A native `.compact` DatePicker
    /// brings its own grey chip, which reads as a system control dropped into
    /// the middle of the form.
    ///
    /// `FieldDate` draws it.
    private var dateField: some View {
        LabelledField("Date bought", isLast: true) {
            Button {
                showsDatePicker = true
            } label: {
                FieldDate(date: viewModel.purchaseDate)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Date bought")
            .accessibilityValue(viewModel.purchaseDate.formatted(date: .long, time: .omitted))
            .popover(isPresented: $showsDatePicker) {
                DatePicker(
                    "Date bought",
                    selection: $viewModel.purchaseDate,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .labelsHidden()
                .tint(theme.colors.brass)
                // A graphical picker reports a tiny ideal width, and the
                // popover honours it — without a floor the calendar collapses
                // into an unusable vertical sliver.
                .frame(minWidth: 320, minHeight: 350)
                .padding(16)
                // Without this a popover becomes a full sheet on iPhone, which
                // is far heavier than picking a date warrants.
                .presentationCompactAdaptation(.popover)
            }
        }
    }

    private var keepField: some View {
        RatingField(title: "Keep", count: DesireLevel.allCases.count, value: $viewModel.desireToKeep) {
            DesireLevel(clamping: $0).summary
        }
    }

    // MARK: - Optional fields

    private var moreDetails: some View {
        VStack(alignment: .leading, spacing: 0) {
            theme.colors.rule.frame(height: theme.metrics.hairline)

            // Toggled without an animation, deliberately. Animating the
            // insert made SwiftUI lay the whole optional section out at the
            // scroll content's origin for the duration of the transition, so
            // it ghosted across the entire form from the top of the screen on
            // every open and close — caught on a frame capture, and neither
            // an explicit transition nor a nil-animation transaction on the
            // inserted subtree stopped it. Snapping is honest; a real fold
            // would mean measuring the section's height and animating that,
            // which is a bigger change than this glitch warrants.
            Button {
                viewModel.showsMoreDetails.toggle()
            } label: {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("More details")
                            .font(theme.typography.rowTitle)
                            .foregroundStyle(theme.colors.ink)
                        Text("Optional — add now or later")
                            .font(theme.typography.italic)
                            .foregroundStyle(theme.colors.muted)
                    }
                    Spacer()
                    Image(systemName: viewModel.showsMoreDetails ? "minus" : "plus")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(theme.colors.brass)
                }
                .padding(.vertical, 14)
                // Without this only the glyph reliably takes the tap — the
                // label and the gap between them don't, so the row looks
                // tappable across its width and mostly isn't.
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(viewModel.showsMoreDetails ? "Hide more details" : "Show more details")

            if viewModel.showsMoreDetails {
                optionalFields
            }
        }
    }

    private var optionalFields: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !viewModel.isEditing {
                photos(label: "Photos").padding(.top, 10)
            }

            VStack(alignment: .leading, spacing: Self.sectionGap) {
                LabelledField("Current value", isLast: true) {
                    MoneyField(
                        label: "Current value", entry: $viewModel.currentValueEntry,
                        currencyCode: viewModel.currencyCode, hint: "Not yet estimated",
                        isInvalid: !viewModel.validationErrors.isDisjoint(with: [.currentValueNegative, .currentValueUnreadable])
                    )
                }
                .refusable(refusal(of: .currentValue), id: ItemFormViewModel.Field.currentValue)

                // 020 (plan §6): bought new or used, directly above Condition,
                // which keeps its notes beneath it. Unselected until the person
                // says.
                NewOrUsedField(label: NewOrUsedCopy.boughtLabel, identifier: "bought", selection: $viewModel.bought)

                conditionField
            }

            LabelledField("Condition notes") {
                plainTextField("Any specifics", label: "Condition notes", text: $viewModel.conditionNotes, axis: .vertical, focus: $isTypingConditionNotes)
            }
            .staysInView(whileFocused: isTypingConditionNotes, id: "conditionNotes")
            LabelledField("Serial number") {
                plainTextField("If it has one", label: "Serial number", text: $viewModel.serialNumber)
            }
            // 002 Amendment A: optional, four digits, no prompt — the spec
            // gives this field a label and nothing else, and an invented
            // sample year would read as a default.
            LabelledField(MarketCopy.yearLabel) {
                plainTextField(
                    "", label: MarketCopy.yearLabel, text: $viewModel.yearText,
                    isInvalid: viewModel.validationErrors.contains(.yearInvalid)
                )
                .keyboardType(.numberPad)
            }
            .refusable(refusal(of: .year), id: ItemFormViewModel.Field.year)
            LabelledField("Bought from", isLast: true) {
                plainTextField("Reverb, a shop, a person", label: "Bought from",
                               text: $viewModel.purchaseLocation)
            }
            LabelledField("Notes") {
                plainTextField("Anything worth remembering", label: "Notes", text: $viewModel.notes, axis: .vertical, focus: $isTypingNotes)
            }
            .staysInView(whileFocused: isTypingNotes, id: "notes")
            .environment(\.fieldArrangement, .prose)
            .padding(.top, Self.sectionGap)
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var conditionField: some View {
        RatingField(title: "Condition", count: Condition.allCases.count, value: $viewModel.condition.grade) {
            Condition(grade: $0)?.title ?? ""
        }
    }

    // MARK: - Save

    /// The one button, on every size of phone and text. VoiceOver hears what it
    /// saves.
    private var saveBar: some View {
        VStack(spacing: 10) {
            Button(action: save) {
                Text("Save").frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.solid))
            .accessibilityLabel(viewModel.isEditing ? "Save changes" : "Save item")
            .padding(.horizontal, theme.metrics.gutter)

            if !isLargest {
                caption
            }
        }
        .padding(.top, 14)
        .padding(.bottom, isLargest ? 10 : 0)
    }

    private var caption: some View {
        SaveCaption(text: saveCaption, isRejected: viewModel.refusalSentence != nil)
    }

    /// Design's caption says where the item goes. When something's missing, or
    /// the store refuses, that slot says so instead of a second message
    /// somewhere else.
    private var saveCaption: String {
        viewModel.refusalSentence ?? SaveCaption.text(for: storageMode, noun: "library")
    }

    /// At the accessibility sizes the sentence stands under the first field
    /// refused, since the end of the form can be screens away.
    private func refusal(of field: ItemFormViewModel.Field) -> FieldRefusal {
        FieldRefusal(
            isMarked: viewModel.refusedFields.contains(field),
            sentence: isLargest && viewModel.refusal?.first == field ? viewModel.refusalSentence : nil
        )
    }

    private func save() {
        if viewModel.save() { dismiss() }
    }

    // MARK: - The plain fields

    /// - Parameters:
    ///   - label: what the field *is*, for VoiceOver. Separate from the prompt
    ///     on purpose: these prompts are hints, not names. "If it has one"
    ///     tells someone nothing about a serial number, and it's the only thing
    ///     they'd hear without this.
    ///   - axis: vertical for a note, which grows and keeps its line breaks. A
    ///     one-line field turns them into spaces at the first key.
    private func plainTextField(
        _ prompt: String,
        label: String,
        text: Binding<String>,
        axis: Axis = .horizontal,
        focus: FocusState<Bool>.Binding? = nil,
        isInvalid: Bool = false
    ) -> some View {
        TextField(prompt, text: text, prompt: FieldStyle.prompt(prompt, theme), axis: axis)
            .autocorrectionDisabled()
            .accessibilityLabel(label)
            .fieldStyle(text.wrappedValue, hint: prompt, isInvalid: isInvalid, focus: focus)
    }
}

/// The form's title and its Cancel, in the place of a navigation bar. Pinned,
/// it gets a line once the form has scrolled under it.
struct ItemFormHeader: View {
    /// None on the purchase sheet, whose one button says what it does.
    let title: String?
    var name: String?
    var cancelLabel = "Cancel"
    let scroll: HeaderScroll
    let cancel: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Cancel stands on the title's own line, and over it at the
        // accessibility sizes.
        let isStacked = typeSize.isAccessibilitySize
        let layout = isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 14))

        layout {
            if isStacked {
                CancelButton(label: cancelLabel, action: cancel)
            }
            VStack(alignment: .leading, spacing: 0) {
                if let title {
                    Text(title)
                        .serif(.heading)
                        .foregroundStyle(theme.colors.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                if let name, !name.isEmpty {
                    Text(name)
                        .font(theme.typography.italic)
                        .foregroundStyle(theme.colors.muted)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            if !isStacked {
                // As much above the line as below it, so its area is out of
                // the title's way.
                CancelButton(label: cancelLabel, action: cancel).padding(.vertical, -8)
            }
        }
        .padding(EdgeInsets(top: 26, leading: theme.metrics.gutter, bottom: 4, trailing: theme.metrics.gutter))
        .overlay(alignment: .bottom) {
            theme.colors.rule
                .frame(height: theme.metrics.hairline)
                .opacity(scroll.isScrolled && !isStacked ? 1 : 0)
                .animation(theme.metrics.motion(reduceMotion: reduceMotion), value: scroll.isScrolled)
        }
    }
}

struct CancelButton: View {
    var label = "Cancel"
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(theme.typography.body)
                .foregroundStyle(theme.colors.ink)
                .frame(minWidth: TroveButtonStyle.tapHeight, minHeight: TroveButtonStyle.tapHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        ItemFormView(
            modelContext: ModelContext(
                try! ModelContainer(
                    for: TroveSchema.combinedSchema,
                    configurations: ModelConfiguration(schema: TroveSchema.combinedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
                )
            )
        )
    }
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}

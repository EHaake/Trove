import SwiftData
import SwiftUI

/// Add or edit an owned item, following `design/screens/Trove Item Form.png`.
///
/// The four required fields lead; everything optional sits behind "More
/// details". The spec's quick-add bar is the reason — this screen gets used
/// constantly and shouldn't march the user through fields they don't have to
/// hand.
struct ItemFormView: View {
    @State private var viewModel: ItemFormViewModel
    @State private var showsMoreDetails = false
    @State private var showsDatePicker = false

    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.storageMode) private var storageMode

    init(modelContext: ModelContext, editing item: Item? = nil) {
        _viewModel = State(initialValue: ItemFormViewModel(modelContext: modelContext, editing: item))
    }

    private var title: String { viewModel.isEditing ? "Edit item" : "Add item" }

    var body: some View {
        ZStack {
            theme.colors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: theme.metrics.sectionGap) {
                        nameField
                        CategoryPickerField(
                            suggestions: viewModel.categorySuggestions,
                            categoryPath: $viewModel.categoryPath,
                            isInvalid: viewModel.validationErrors.contains(.categoryMissing)
                        )
                        priceAndDate
                        desireCard
                        moreDetails
                    }
                    .padding(.horizontal, theme.metrics.screenGutter)
                    .padding(.top, theme.metrics.sectionGap)
                    .padding(.bottom, theme.metrics.sectionGap)
                }

                saveBar
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
                    .foregroundStyle(theme.colors.textBody)
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", action: save)
                    .foregroundStyle(theme.colors.accentBrass)
            }
        }
        .onAppear {
            viewModel.loadCategorySuggestions()
            // An item being edited usually has optional fields filled in
            // already, so hiding them behind a closed disclosure would make
            // them look lost.
            showsMoreDetails = viewModel.isEditing
        }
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

    /// Find a photo… — outlined, because it fetches, as the detail screen's
    /// action is (plan §6). Shown only while `canFindPhoto` (no owned photo yet).
    private var findPhotoAction: some View {
        Button(action: viewModel.findPhoto) {
            Text(StockPhotoCopy.findAPhoto).frame(maxWidth: .infinity)
        }
        .buttonStyle(TroveButtonStyle(.outline))
        .accessibilityIdentifier("stockphoto.find")
    }

    // MARK: - Required fields

    private var nameField: some View {
        LabelledField("Name") {
            plainTextField(
                "Leica M6", label: "Name", text: $viewModel.name,
                isInvalid: viewModel.validationErrors.contains(.nameMissing)
            )
        }
    }

    private var priceAndDate: some View {
        HStack(alignment: .top, spacing: theme.metrics.rowGap) {
            LabelledField("Price paid") {
                TextField(
                    "0", value: $viewModel.purchasePrice, format: .moneyInput, prompt: FieldStyle.prompt("0")
                )
                .keyboardType(.decimalPad)
                // Without this the field's accessibility label is its
                // placeholder, "0" — the visible "Price paid" above is
                // a separate `Text`, so nothing connects the two.
                .accessibilityLabel("Price paid")
                .fieldStyle(
                    viewModel.purchasePrice?.formatted(.moneyInput) ?? "", hint: "0", symbol: "$",
                    isInvalid: viewModel.validationErrors.contains(.priceNegative)
                        || viewModel.validationErrors.contains(.priceMissing)
                )
            }

            dateField
        }
        // The row takes its height from the taller field and both fill it, so
        // their rules are level.
        .fixedSize(horizontal: false, vertical: true)
    }

    /// A plain button on the same line as every other field, with the
    /// real picker in a popover behind it. A native `.compact` DatePicker
    /// brings its own grey chip, which reads as a system control dropped into
    /// the middle of the form.
    ///
    /// `FieldDate` draws it.
    private var dateField: some View {
        LabelledField("Date bought") {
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
                .tint(theme.colors.accentBrass)
                // A graphical picker reports a tiny ideal width, and the
                // popover honours it — without a floor the calendar collapses
                // into an unusable vertical sliver.
                .frame(minWidth: 320, minHeight: 350)
                .padding(theme.metrics.cardPadding)
                // Without this a popover becomes a full sheet on iPhone, which
                // is far heavier than picking a date warrants.
                .presentationCompactAdaptation(.popover)
            }
        }
    }

    private var desireCard: some View {
        HStack(spacing: theme.metrics.cardPadding) {
            DesireDial(value: $viewModel.desireToKeep, diameter: 84, isInteractive: true)
                // Trim the dial's blank quarter so the card's padding can be
                // symmetric and still *look* it — see `emptyBottomInset`.
                .padding(.bottom, -DesireDial.emptyBottomInset(diameter: 84))
                .padding(.top, DesireDial.knobOverhang(diameter: 84))

            VStack(alignment: .leading, spacing: 6) {
                Text("Desire to keep").monoLabel()
                Text(DesireLevel(clamping: viewModel.desireToKeep).summary)
                    .font(theme.typography.rowTitle)
                    .foregroundStyle(theme.colors.textPrimary)

                HStack {
                    Text("Sell").monoLabel(color: theme.colors.red)
                    Spacer()
                    Text("Keep").monoLabel(color: theme.colors.accentBrass)
                }
                .padding(.top, 2)
            }
        }
        .padding(theme.metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .extrudedPlate()
    }

    // MARK: - Optional fields

    private var moreDetails: some View {
        VStack(alignment: .leading, spacing: theme.metrics.sectionGap) {
            Divider().overlay(theme.colors.divider)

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
                showsMoreDetails.toggle()
            } label: {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("More details")
                            .font(theme.typography.rowTitle)
                            .foregroundStyle(theme.colors.textPrimary)
                        Text("Optional — add now or later")
                            .font(theme.typography.body)
                            .foregroundStyle(theme.colors.textQuiet)
                    }
                    Spacer()
                    Image(systemName: showsMoreDetails ? "minus" : "plus")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(theme.colors.accentBrass)
                }
                // Without this only the glyph reliably takes the tap — the
                // label and the gap between them don't, so the row looks
                // tappable across its width and mostly isn't.
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(showsMoreDetails ? "Hide more details" : "Show more details")

            if showsMoreDetails {
                optionalFields
            }

            Divider().overlay(theme.colors.divider)
        }
    }

    private var optionalFields: some View {
        VStack(alignment: .leading, spacing: theme.metrics.sectionGap) {
            PhotoPickerField(photos: $viewModel.photos)

            if viewModel.canFindPhoto {
                findPhotoAction
            }

            LabelledField("Current value") {
                TextField(
                    "Not yet estimated", value: $viewModel.currentValue, format: .moneyInput,
                    prompt: FieldStyle.prompt("Not yet estimated")
                )
                .keyboardType(.decimalPad)
                .accessibilityLabel("Current value")
                .fieldStyle(
                    viewModel.currentValue?.formatted(.moneyInput) ?? "", hint: "Not yet estimated", symbol: "$",
                    isInvalid: viewModel.validationErrors.contains(.currentValueNegative)
                )
            }

            // 020 (plan §6): bought new or used, directly above the condition
            // row so the two chip rows sit together and Condition keeps its
            // notes beneath it. Unselected until the person says.
            NewOrUsedField(label: NewOrUsedCopy.boughtLabel, identifier: "bought", selection: $viewModel.bought)

            ConditionField(label: "Condition", selection: $viewModel.condition)

            LabelledField("Condition notes") {
                plainTextField("Any specifics", label: "Condition notes", text: $viewModel.conditionNotes)
            }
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
            LabelledField("Bought from") {
                plainTextField("Reverb, a shop, a person", label: "Bought from",
                               text: $viewModel.purchaseLocation)
            }
            LabelledField("Notes") {
                plainTextField("Anything worth remembering", label: "Notes", text: $viewModel.notes)
            }
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    // MARK: - Save

    private var saveBar: some View {
        VStack(spacing: 10) {
            Divider().overlay(theme.colors.divider)

            Button(action: save) {
                Text(viewModel.isEditing ? "Save changes" : "Save item")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.solid))
            .padding(.horizontal, theme.metrics.screenGutter)

            SaveCaption(text: saveCaption, isRejected: validationSummary != nil)
        }
        .padding(.top, 10)
        .background(theme.colors.background)
    }

    /// Design's caption says where the item goes. When something's missing,
    /// that slot says what instead of adding a second message somewhere else.
    private var saveCaption: String {
        validationSummary ?? SaveCaption.text(for: storageMode, noun: "library")
    }

    private var validationSummary: String? {
        let errors = viewModel.validationErrors
        guard !errors.isEmpty else { return nil }

        var missing: [String] = []
        if errors.contains(.nameMissing) { missing.append("name") }
        if errors.contains(.categoryMissing) { missing.append("category") }
        if errors.contains(.priceMissing) { missing.append("a price") }
        if errors.contains(.priceNegative) { missing.append("a price of zero or more") }
        if errors.contains(.currentValueNegative) { missing.append("a value of zero or more") }

        // The year's message is a whole sentence from MarketCopy rather than
        // one more item for the "Needs" list, so it's appended to the caption
        // instead of folded into it. The caption is still the form's only
        // error surface.
        let needs = missing.isEmpty ? nil : "Needs \(missing.formatted(.list(type: .and)))"
        let year = errors.contains(.yearInvalid)
            ? MarketCopy.yearValidationError(nextYear: viewModel.maximumYear)
            : nil
        return [needs, year].compactMap { $0 }.joined(separator: " ")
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
    private func plainTextField(
        _ prompt: String,
        label: String,
        text: Binding<String>,
        isInvalid: Bool = false
    ) -> some View {
        TextField(prompt, text: text, prompt: FieldStyle.prompt(prompt))
            .autocorrectionDisabled()
            .accessibilityLabel(label)
            .fieldStyle(text.wrappedValue, hint: prompt, isInvalid: isInvalid)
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

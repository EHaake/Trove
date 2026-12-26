import SwiftData
import SwiftUI

/// Add or edit a wishlist item: what you want, its category, what you think
/// it'll cost, how much you want it, photos and notes. In the item form's
/// arrangement (`025` plan §14 D8), with no disclosure: there are few fields,
/// and none is optional enough to hide.
struct WishlistFormView: View {
    @State private var viewModel: WishlistFormViewModel
    @State private var scroll = HeaderScroll()
    @FocusState private var isTypingNotes: Bool
    /// What the entry was called when the form opened.
    private let savedName: String?
    private let onSaved: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss
    @Environment(\.storageMode) private var storageMode

    /// - Parameters:
    ///   - saveContext: the view model's, for a test whose store refuses.
    ///   - onSaved: called just before the form closes on a save.
    init(
        modelContext: ModelContext, editing item: WishlistItem? = nil,
        saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() },
        onSaved: @escaping () -> Void = {}
    ) {
        _viewModel = State(
            initialValue: WishlistFormViewModel(modelContext: modelContext, editing: item, saveContext: saveContext)
        )
        savedName = item?.name
        self.onSaved = onSaved
    }

    private var title: String { viewModel.isEditing ? "Edit wanted item" : "Add wanted item" }

    private var isLargest: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        FormLayout(refusal: viewModel.refusal, scroll: scroll, foot: 0) {
            ItemFormHeader(title: title, name: savedName, scroll: scroll) { dismiss() }
        } fields: {
            fields
        } save: {
            saveButton
        } caption: {
            SaveCaption(text: saveCaption, isRejected: viewModel.refusalSentence != nil)
        }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .onAppear(perform: viewModel.loadCategorySuggestions)
        // 005 (plan §6): the stock-photo sheet, two phases — the one-time
        // notice in front of the picker, or the picker itself. Mirrors the item
        // form's `photoSheet`; the form has no `load()` to run on dismiss, so
        // `onDismiss` is omitted.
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

    // MARK: - Fields

    private var fields: some View {
        VStack(alignment: .leading, spacing: 0) {
            nameField
            CategoryPickerField(
                suggestions: viewModel.categorySuggestions,
                categoryPath: $viewModel.categoryPath,
                isInvalid: viewModel.validationErrors.contains(.categoryMissing)
            )
            .refusable(refusal(of: .category), id: WishlistFormViewModel.Field.category)
            costField
            VStack(alignment: .leading, spacing: Self.sectionGap) {
                desireField
                lookingForField
                photosField
            }
            .padding(.top, Self.sectionGap)
            yearField.padding(.top, 10)
            notesField.padding(.top, Self.sectionGap)
        }
    }

    /// Above a label that stands over its field.
    private static let sectionGap: CGFloat = 24

    /// Design labels this "WHAT DO YOU WANT" rather than "Name" — the one
    /// place the wishlist form deliberately doesn't mirror the item form,
    /// because the question really is different.
    private var nameField: some View {
        LabelledField("What do you want") {
            TextField(
                "What do you want", text: $viewModel.name, prompt: FieldStyle.prompt("Summicron 35mm f/2", theme)
            )
            .autocorrectionDisabled()
            // A `prompt:` takes the placeholder slot and leaves the title
            // unused, so without this the field is named after the example.
            .accessibilityLabel("What do you want")
            .fieldStyle(
                viewModel.name, hint: "Summicron 35mm f/2",
                isInvalid: viewModel.validationErrors.contains(.nameMissing)
            )
        }
        .refusable(refusal(of: .name), id: WishlistFormViewModel.Field.name)
    }

    /// The cost, with the quick-picks beneath.
    private var costField: some View {
        VStack(alignment: .leading, spacing: 14) {
            LabelledField("Estimated cost") {
                MoneyField(
                    label: "Estimated cost", entry: $viewModel.estimatedCostEntry, currencyCode: viewModel.currencyCode,
                    isInvalid: !viewModel.validationErrors.isDisjoint(with: [.costMissing, .costNegative, .costUnreadable])
                )
            }
            .refusable(refusal(of: .cost), id: WishlistFormViewModel.Field.cost)

            presets
        }
    }

    private var presets: some View {
        WrapLayout {
            ForEach(WishlistFormViewModel.costPresets, id: \.self) { amount in
                ChoiceChip(
                    title: Money.cents(from: amount).formattedAsWholeCurrency(currencyCode: viewModel.currencyCode),
                    isSelected: viewModel.isSelected(preset: amount)
                ) {
                    viewModel.estimatedCost = amount
                }
            }
        }
    }

    private var desireField: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How much do you want it").eyebrow()
            DesireToOwnChips(value: $viewModel.desireToOwn)
        }
    }

    /// 020: new or used, as a preference — optional, neither chip selected
    /// until the person picks one, and the selected one clears on a second
    /// tap. Directly under the desire chips (plan §6): the two say how the
    /// thing is wanted, before the fields that describe it.
    private var lookingForField: some View {
        NewOrUsedField(
            label: NewOrUsedCopy.lookingForLabel,
            identifier: "lookingFor",
            selection: $viewModel.lookingFor
        )
    }

    /// The strip of tiles, and Find a photo… right under it while there is no
    /// photo of the person's own, as on the item form.
    private var photosField: some View {
        VStack(alignment: .leading, spacing: 4) {
            PhotoPickerField(
                photos: $viewModel.photos,
                drawing: .matching(categoryPath: viewModel.categoryPath, name: viewModel.name),
                categoryPath: viewModel.categoryPath
            )
            if viewModel.canFindPhoto {
                Button(StockPhotoCopy.findAPhoto, action: viewModel.findPhoto)
                    .buttonStyle(TroveButtonStyle(.text))
                    .accessibilityIdentifier("stockphoto.find")
            }
        }
    }

    /// 002 Amendment A: optional, four digits, no prompt — the spec gives this
    /// field a label and nothing else, so an invented sample year would read
    /// as a default. The empty prompt costs the field its implicit
    /// accessibility label, hence the explicit one (the same trap `nameField`
    /// documents). It keeps its rule at rest, though nothing follows it in its
    /// group: with no prompt, nothing else shows an empty field.
    private var yearField: some View {
        LabelledField(MarketCopy.yearLabel) {
            TextField(MarketCopy.yearLabel, text: $viewModel.yearText, prompt: FieldStyle.prompt("", theme))
                .keyboardType(.numberPad)
                .accessibilityLabel(MarketCopy.yearLabel)
                .fieldStyle(
                    viewModel.yearText, hint: "",
                    isInvalid: viewModel.validationErrors.contains(.yearInvalid)
                )
        }
        .refusable(refusal(of: .year), id: WishlistFormViewModel.Field.year)
    }

    /// The one field that grows as it is typed into.
    private var notesField: some View {
        LabelledField("Notes") {
            TextField(
                "Notes", text: $viewModel.notes,
                prompt: FieldStyle.prompt("Version, seller, condition you'd accept.", theme), axis: .vertical
            )
            .accessibilityLabel("Notes")
            .fieldStyle(viewModel.notes, hint: "Version, seller, condition you'd accept.", focus: $isTypingNotes)
        }
        .staysInView(whileFocused: isTypingNotes, id: "notes")
        .environment(\.fieldArrangement, .prose)
    }

    // MARK: - Save

    /// VoiceOver hears what it saves.
    private var saveButton: some View {
        Button(action: save) {
            Text("Save").frame(maxWidth: .infinity)
        }
        .buttonStyle(TroveButtonStyle(.solid))
        .accessibilityLabel(viewModel.isEditing ? "Save changes" : "Save to wishlist")
    }

    /// Design's caption here reads "APPEARS IN SELL PLANS RIGHT AWAY", which
    /// describes the wrong direction — a wishlist item *has* a sell plan, it
    /// doesn't appear in other items'. This says what's true instead.
    private var saveCaption: String {
        viewModel.refusalSentence ?? SaveCaption.text(for: storageMode, noun: "wishlist")
    }

    /// As in the item form: at the accessibility sizes the sentence stands under
    /// the field.
    private func refusal(of field: WishlistFormViewModel.Field) -> FieldRefusal {
        FieldRefusal(
            isMarked: viewModel.refusedFields.contains(field),
            sentence: isLargest && viewModel.refusal?.first == field ? viewModel.refusalSentence : nil
        )
    }

    private func save() {
        guard viewModel.save() else { return }
        onSaved()
        dismiss()
    }
}

#Preview {
    let container = try! ModelContainer(
        for: TroveSchema.combinedSchema,
        configurations: ModelConfiguration(schema: TroveSchema.combinedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    )
    let context = ModelContext(container)
    context.insert(Item(name: "Leica M6", categoryPath: "Photography/Cameras"))
    context.insert(Item(name: "Blues Junior", categoryPath: "Music/Amps"))

    return NavigationStack {
        WishlistFormView(modelContext: context)
    }
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}

import SwiftData
import SwiftUI

/// Add or edit a wishlist item, following
/// `design/screens/Trove Wishlist Form.png`: what you want, its category, what
/// you think it'll cost, photos, and notes.
///
/// Shorter than the item form and with no disclosure — there are only five
/// fields, and none of them is optional enough to hide. Design drew this
/// screen without a photo field; spec.md has since brought wishlist photos
/// into scope, and they use the same `PhotoPickerField` the item form does
/// rather than a second, wishlist-shaped one.
struct WishlistFormView: View {
    @State private var viewModel: WishlistFormViewModel

    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.storageMode) private var storageMode

    init(modelContext: ModelContext, editing item: WishlistItem? = nil) {
        _viewModel = State(
            initialValue: WishlistFormViewModel(modelContext: modelContext, editing: item)
        )
    }

    private var title: String { viewModel.isEditing ? "Edit wanted item" : "Add wanted item" }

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
                        costField
                        desireField
                        lookingForField
                        // After the required trio, before notes — the same
                        // order the item form uses among its optional fields,
                        // since the two sit one tab apart.
                        PhotoPickerField(photos: $viewModel.photos)
                        if viewModel.canFindPhoto {
                            findPhotoAction
                        }
                        yearField
                        notesField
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

    /// Find a photo… — outlined, because it fetches, as the item form's action
    /// is (plan §6). Shown only while `canFindPhoto` (no owned photo yet).
    private var findPhotoAction: some View {
        Button(action: viewModel.findPhoto) {
            Text(StockPhotoCopy.findAPhoto).frame(maxWidth: .infinity)
        }
        .buttonStyle(TroveButtonStyle(.outline))
        .accessibilityIdentifier("stockphoto.find")
    }

    // MARK: - Fields

    /// Design labels this "WHAT DO YOU WANT" rather than "Name" — the one
    /// place the wishlist form deliberately doesn't mirror the item form,
    /// because the question really is different.
    private var nameField: some View {
        LabelledField("What do you want") {
            TextField(
                "What do you want", text: $viewModel.name, prompt: FieldStyle.prompt("Summicron 35mm f/2")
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
    }

    /// The cost, with the quick-picks beneath.
    private var costField: some View {
        VStack(alignment: .leading, spacing: 14) {
            LabelledField("Estimated cost") {
                TextField(
                    "0", value: $viewModel.estimatedCost, format: .moneyInput, prompt: FieldStyle.prompt("0")
                )
                .keyboardType(.decimalPad)
                .accessibilityLabel("Estimated cost")
                .fieldStyle(
                    viewModel.estimatedCost?.formatted(.moneyInput) ?? "", hint: "0",
                    symbol: Currency.symbol(for: "USD"),
                    isInvalid: viewModel.validationErrors.contains(.costMissing)
                        || viewModel.validationErrors.contains(.costNegative)
                )
            }

            presets
        }
    }

    private var presets: some View {
        WrapLayout {
            ForEach(WishlistFormViewModel.costPresets, id: \.self) { amount in
                ChoiceChip(
                    title: Money.cents(from: amount).formattedAsWholeCurrency(currencyCode: "USD"),
                    isSelected: viewModel.isSelected(preset: amount)
                ) {
                    viewModel.estimatedCost = amount
                }
            }
        }
    }

    /// Labeled here, unlabeled in list rows — this is where the user sets the
    /// value and learns what the three levels mean, so the word carries its
    /// weight; repeating it down every row of a scrolling list wouldn't.
    private var desireField: some View {
        VStack(alignment: .leading, spacing: theme.metrics.fieldGap) {
            Text("How much do you want it").monoLabel()
            DesireGauge(
                value: $viewModel.desireToOwn,
                maxSegmentHeight: 18,
                segmentWidth: 30,
                showsLabel: true,
                isInteractive: true
            )
            .padding(.vertical, theme.metrics.fieldPaddingVertical)
            .padding(.horizontal, theme.metrics.fieldPaddingHorizontal)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(PlateSurface())
        }
    }

    /// 020: new or used, as a preference — optional, neither chip selected
    /// until the person picks one, and the selected one clears on a second
    /// tap. Directly under the desire gauge (plan §6): the two say how the
    /// thing is wanted, before the fields that describe it.
    private var lookingForField: some View {
        NewOrUsedField(
            label: NewOrUsedCopy.lookingForLabel,
            identifier: "lookingFor",
            selection: $viewModel.lookingFor
        )
    }

    /// 002 Amendment A: optional, four digits, no prompt — the spec gives this
    /// field a label and nothing else, so an invented sample year would read
    /// as a default. The empty prompt costs the field its implicit
    /// accessibility label, hence the explicit one (the same trap `nameField`
    /// documents).
    private var yearField: some View {
        LabelledField(MarketCopy.yearLabel) {
            TextField(MarketCopy.yearLabel, text: $viewModel.yearText, prompt: FieldStyle.prompt(""))
                .keyboardType(.numberPad)
                .accessibilityLabel(MarketCopy.yearLabel)
                .fieldStyle(
                    viewModel.yearText, hint: "",
                    isInvalid: viewModel.validationErrors.contains(.yearInvalid)
                )
        }
    }

    /// The one field that grows as it is typed into, and has no other limit.
    private var notesField: some View {
        LabelledField("Notes") {
            TextField(
                "Notes", text: $viewModel.notes,
                prompt: FieldStyle.prompt("Version, seller, condition you'd accept."), axis: .vertical
            )
            .lineLimit(4...)
            .accessibilityLabel("Notes")
            .fieldStyle(viewModel.notes, hint: "Version, seller, condition you'd accept.")
        }
    }

    // MARK: - Save

    private var saveBar: some View {
        VStack(spacing: 10) {
            Divider().overlay(theme.colors.divider)

            Button(action: save) {
                Text(viewModel.isEditing ? "Save changes" : "Save to wishlist")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.solid))
            .padding(.horizontal, theme.metrics.screenGutter)

            SaveCaption(text: saveCaption, isRejected: validationSummary != nil)
        }
        .padding(.top, 10)
        .background(theme.colors.background)
    }

    /// Design's caption here reads "APPEARS IN SELL PLANS RIGHT AWAY", which
    /// describes the wrong direction — a wishlist item *has* a sell plan, it
    /// doesn't appear in other items'. This says what's true instead.
    private var saveCaption: String {
        validationSummary ?? SaveCaption.text(for: storageMode, noun: "wishlist")
    }

    private var validationSummary: String? {
        let errors = viewModel.validationErrors
        guard !errors.isEmpty else { return nil }

        var missing: [String] = []
        if errors.contains(.nameMissing) { missing.append("a name") }
        if errors.contains(.categoryMissing) { missing.append("category") }
        if errors.contains(.costMissing) { missing.append("an estimated cost") }
        if errors.contains(.costNegative) { missing.append("a cost of zero or more") }

        // The year's message is a whole sentence from MarketCopy rather than
        // one more item for the "Needs" list, so it's appended to the caption
        // instead of folded into it — the item form does the same.
        let needs = missing.isEmpty ? nil : "Needs \(missing.formatted(.list(type: .and)))"
        let year = errors.contains(.yearInvalid)
            ? MarketCopy.yearValidationError(nextYear: viewModel.maximumYear)
            : nil
        return [needs, year].compactMap { $0 }.joined(separator: " ")
    }

    private func save() {
        if viewModel.save() { dismiss() }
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

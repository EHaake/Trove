import SwiftUI

/// The purchase sheet — Mark as bought (015 plan §7). One mode, unlike the
/// sale sheet: a wanted entry is bought once, and there is nothing to go back
/// and edit.
///
/// A twin file rather than a mode on `SaleFormView` (plan Q8): the fields
/// differ — Condition instead of a note, and a comparison line under the
/// price. Both take the item form's arrangement (`025` plan §14 D8), and the
/// condition is set with the numerals both forms share, `RatingField`.
///
/// It is hosted from the wishlist, the wanted-entry page, the Sell Plan and
/// Plans, and it writes nothing itself: confirming hands
/// `PurchaseFormViewModel.purchase()`'s value to `confirm`, and whoever
/// presented the sheet decides what to record. That is why this file never
/// touches a `ModelContext` — the same rule the sale sheet holds.
///
/// One deliberate divergence from the twin (plan Q9): the date popover is
/// **unbounded**. The sale sheet bounds its picker at `now()`, because a sale
/// in the future is not a sale; this sheet fills `Item.purchaseDate`, whose
/// own editor — `ItemFormView`'s "Date bought" — takes any date at all, and a
/// sheet that refuses what the Edit screen accepts is one rule with two
/// answers.
///
/// A second deliberate divergence (015 T012a, the person's decision): this
/// sheet carries **no title**, only Cancel. It read "Mark as bought", which is
/// what the button reads, so the title is what went.
///
/// Every word comes from `PurchaseCopy`, never typed here, so the sheet and
/// the rest of the spec's surfaces cannot drift apart — bar the Bought
/// field's (020), which come from `NewOrUsedCopy` for the same reason: the
/// item form shows the same field.
struct PurchaseFormView: View {
    @State private var viewModel: PurchaseFormViewModel
    private let confirm: (Purchase) -> String?
    private let cancel: () -> Void

    @State private var showsDatePicker = false
    @State private var scroll = HeaderScroll()

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The view model is made by the host screen
    /// (`makePurchaseFormViewModel()`), so the seed comes from there. Held in
    /// `@State`, so the sheet's body being re-evaluated doesn't throw away
    /// what's been typed.
    ///
    /// - Parameter confirm: records the purchase and closes the sheet, or
    ///   answers why it was refused, and the sheet stays to say it.
    init(
        viewModel: PurchaseFormViewModel,
        confirm: @escaping (Purchase) -> String?,
        cancel: @escaping () -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.confirm = confirm
        self.cancel = cancel
    }

    /// At the accessibility sizes only the button is pinned.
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
                            .environment(\.fieldArrangement, .beside)
                            .padding(EdgeInsets(
                                top: 4, leading: theme.metrics.gutter, bottom: 8, trailing: theme.metrics.gutter
                            ))
                        // For a refused field it stands under that instead.
                        if isLargest, viewModel.refusal?.first == nil {
                            refusalSentence.padding(.top, 24).id(FieldRefusal.sentenceID)
                        }
                    }
                }
                // A few short fields needn't fill the sheet, and a form that
                // rubber-bands over empty space reads as broken.
                .scrollBounceBehavior(.basedOnSize)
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
        // Not the sale sheet's half height, whose edge hid the condition.
        .presentationDetents([.large])
    }

    /// Confirming validates first. A sheet that is refused, by its price or by
    /// the store, stays open and says why.
    private func record() {
        guard let purchase = viewModel.purchase() else { return }
        if let message = confirm(purchase) { viewModel.storeRefused(saying: message) }
    }

    // MARK: - Fields

    private var header: some View {
        ItemFormHeader(title: nil, cancelLabel: PurchaseCopy.cancel, scroll: scroll, cancel: cancel)
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 0) {
            priceField
            comparison
            dateField
            boughtFromField
            boughtField.padding(.top, Self.sectionGap)
            conditionField.padding(.top, Self.sectionGap)
        }
    }

    /// Above a label that stands over its field.
    private static let sectionGap: CGFloat = 24

    private var priceField: some View {
        LabelledField(PurchaseCopy.purchasePriceLabel) {
            MoneyField(
                label: PurchaseCopy.purchasePriceLabel, entry: $viewModel.priceEntry, currencyCode: viewModel.currencyCode,
                identifier: "purchase.sheet.price",
                isInvalid: !viewModel.validationErrors.isEmpty
            )
        }
        .refusable(refusal(of: .price), id: PurchaseFormViewModel.Field.price)
    }

    /// The sale sheet's date field with its ceiling removed (Q9): the picker in
    /// the popover is selectable in either direction.
    private var dateField: some View {
        LabelledField(PurchaseCopy.purchaseDateLabel) {
            Button {
                showsDatePicker = true
            } label: {
                FieldDate(date: viewModel.date)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(PurchaseCopy.purchaseDateLabel)
            .accessibilityValue(viewModel.date.formatted(date: .long, time: .omitted))
            .popover(isPresented: $showsDatePicker) {
                DatePicker(
                    PurchaseCopy.purchaseDateLabel,
                    selection: $viewModel.date,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .labelsHidden()
                .tint(theme.colors.brass)
                // A graphical picker reports a tiny ideal width and the
                // popover honours it — without a floor the calendar collapses
                // into an unusable sliver.
                .frame(minWidth: 320, minHeight: 350)
                .padding(16)
                // Without this a popover becomes a full sheet on iPhone, which
                // is far heavier than picking a date warrants — and inside a
                // sheet it would cover the form it belongs to.
                .presentationCompactAdaptation(.popover)
            }
        }
    }

    /// How the entered price compares to what the wanted entry estimated, or
    /// nothing at all when they match or there was no estimate — the view
    /// model decides which, and this only places it.
    ///
    /// Quiet supporting text, and deliberately not colour-coded: the spec
    /// calls it an observation, not a verdict, so there is no branch here on
    /// over versus under.
    ///
    /// Sentence case (T011b, the person's decision at the Phase 2 pause,
    /// overturning plan §7's `.monoLabel`). `monoLabel` uppercases and
    /// letterspaces, which drew this line in the identical treatment as the
    /// PURCHASE PRICE label directly above it — a second field label rather
    /// than the observation the spec asks for. The pairing here is the house
    /// one for quiet supporting prose: `note` in `label`.
    @ViewBuilder
    private var comparison: some View {
        if let line = viewModel.comparisonLine {
            Text(line)
                .font(theme.typography.note)
                .foregroundStyle(theme.colors.label)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 8)
                .accessibilityIdentifier("purchase.sheet.comparison")
        }
    }

    private var boughtFromField: some View {
        LabelledField(PurchaseCopy.boughtFromLabel, isLast: true) {
            plainTextField(
                PurchaseCopy.boughtFromPlaceholder,
                label: PurchaseCopy.boughtFromLabel,
                text: $viewModel.location
            )
        }
    }

    /// Bought new or used (020 plan §6) — the shared `NewOrUsedField`, the
    /// one `ItemFormView` composes, between Bought from and Condition. Which
    /// chip opens selected, if either, is the view model's (it seeds from what
    /// the wanted entry was looking for); this only places the field.
    private var boughtField: some View {
        NewOrUsedField(label: NewOrUsedCopy.boughtLabel, identifier: "bought", selection: $viewModel.bought)
    }

    /// `ItemFormView`'s condition field, under the sheet's own label.
    private var conditionField: some View {
        RatingField(
            title: PurchaseCopy.conditionLabel, count: Condition.allCases.count, value: $viewModel.condition.grade
        ) {
            Condition(grade: $0)?.title ?? ""
        }
    }

    // MARK: - Save

    private var saveBar: some View {
        VStack(spacing: 10) {
            Button(action: record) {
                Text(viewModel.confirmLabel).frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.solid))
            .accessibilityIdentifier("purchase.sheet.confirm")
            .padding(.horizontal, theme.metrics.gutter)

            if !isLargest {
                refusalSentence
            }
        }
        .padding(.top, 14)
        .padding(.bottom, 10)
    }

    @ViewBuilder
    private var refusalSentence: some View {
        if let sentence = viewModel.refusalSentence {
            SaveCaption(text: sentence, isRejected: true)
        }
    }

    /// As in the item form: at the accessibility sizes the sentence stands under
    /// the field.
    private func refusal(of field: PurchaseFormViewModel.Field) -> FieldRefusal {
        FieldRefusal(
            isMarked: viewModel.refusedFields.contains(field),
            sentence: isLargest && viewModel.refusal?.first == field ? viewModel.refusalSentence : nil
        )
    }

    // MARK: - The plain fields

    /// - Parameter label: what the field *is*, for VoiceOver. Separate from
    ///   the prompt on purpose: "eBay, Reverb, a friend…" is a hint, and it's
    ///   the only thing someone would hear without this.
    private func plainTextField(
        _ prompt: String,
        label: String,
        text: Binding<String>
    ) -> some View {
        TextField(prompt, text: text, prompt: FieldStyle.prompt(prompt, theme))
            .autocorrectionDisabled()
            .accessibilityLabel(label)
            .fieldStyle(text.wrappedValue, hint: prompt)
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            PurchaseFormView(
                viewModel: PurchaseFormViewModel(estimatedCostCents: 240_000, lookingFor: nil),
                confirm: { _ in nil },
                cancel: {}
            )
        }
        .environment(\.theme, .dark)
        .preferredColorScheme(.dark)
}

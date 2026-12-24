import SwiftUI

/// The sale sheet — Mark as sold and Edit sale, one component in two modes
/// (006 plan §5), in the item form's arrangement (`025` plan §14 D8).
///
/// It is hosted from the item detail page, the Items list and a Sell Plan row,
/// and it writes nothing itself: confirming hands `SaleFormViewModel.sale()`'s
/// value to `confirm`, and whoever presented the sheet decides what to record.
/// That is why this file never touches a `ModelContext` — the same rule the
/// deletion guard already holds every view to.
///
/// The one difference from `ItemFormView.dateField` is the bound —
/// `in: ...viewModel.latestDate` — so a future day cannot be picked at all
/// (spec P2). The bound is the courtesy; `sale()`'s check is what actually
/// refuses one.
///
/// Every word comes from `SaleCopy` or the view model, never typed here, so the
/// sheet and the sold page cannot drift apart.
struct SaleFormView: View {
    @State private var viewModel: SaleFormViewModel
    private let confirm: (Sale) -> String?
    private let cancel: () -> Void

    @State private var showsDatePicker = false
    @State private var scroll = HeaderScroll()
    @FocusState private var isTypingNote: Bool

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The view model is made by the host screen (`makeSaleFormViewModel()`),
    /// so the mode and the seed both come from there. Held in `@State`, so the
    /// sheet's body being re-evaluated doesn't throw away what's been typed.
    ///
    /// - Parameter confirm: records the sale and closes the sheet, or answers
    ///   why the store refused, and the sheet stays to say it.
    init(
        viewModel: SaleFormViewModel,
        confirm: @escaping (Sale) -> String?,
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
                .keepsNotesInView()
                // Four short fields don't fill a tall sheet, and a form that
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
        // The content sits at roughly the medium detent, and the sheet has
        // somewhere to go when the keyboard rises. At the accessibility sizes
        // half a phone can't hold a refused field with its sentence.
        .presentationDetents(isLargest ? [.large] : [.medium, .large])
    }

    /// Confirming validates first. A sheet that is refused, by its fields or by
    /// the store, stays open and says why.
    private func record() {
        guard let sale = viewModel.sale() else { return }
        if let message = confirm(sale) { viewModel.storeRefused(because: message) }
    }

    // MARK: - Fields

    private var header: some View {
        ItemFormHeader(title: viewModel.title, cancelLabel: SaleCopy.cancel, scroll: scroll, cancel: cancel)
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 0) {
            priceField
            dateField
            soldAtField
            noteField
        }
    }

    private var priceField: some View {
        LabelledField(SaleCopy.salePriceLabel) {
            MoneyField(
                label: SaleCopy.salePriceLabel, entry: $viewModel.priceEntry, currencyCode: viewModel.currencyCode,
                identifier: "sale.sheet.price",
                isInvalid: !viewModel.validationErrors.isDisjoint(with: [.priceMissing, .priceNegative, .priceUnreadable])
            )
        }
        .refusable(refusal(of: .price), id: SaleFormViewModel.Field.price)
    }

    /// The item form's date field with a ceiling on it, `viewModel.latestDate`,
    /// so no future day is selectable (spec P2). Read from the view model on
    /// each pass rather than captured, so a sheet left open across midnight
    /// isn't stale.
    private var dateField: some View {
        LabelledField(SaleCopy.soldOnLabel) {
            Button {
                showsDatePicker = true
            } label: {
                FieldDate(date: viewModel.date)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(SaleCopy.soldOnLabel)
            .accessibilityValue(viewModel.date.formatted(date: .long, time: .omitted))
            .popover(isPresented: $showsDatePicker) {
                DatePicker(
                    SaleCopy.soldOnLabel,
                    selection: $viewModel.date,
                    in: ...viewModel.latestDate,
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
        .refusable(refusal(of: .date), id: SaleFormViewModel.Field.date)
    }

    private var soldAtField: some View {
        LabelledField(SaleCopy.soldAtLabel, isLast: true) {
            plainTextField(SaleCopy.soldAtPlaceholder, label: SaleCopy.soldAtLabel, text: $viewModel.location)
        }
    }

    private var noteField: some View {
        LabelledField(SaleCopy.noteLabel) {
            plainTextField(SaleCopy.notePlaceholder, label: SaleCopy.noteLabel, text: $viewModel.note, axis: .vertical, focus: $isTypingNote)
        }
        .staysInView(whileFocused: isTypingNote, id: "note")
        .environment(\.fieldArrangement, .prose)
        .padding(.top, 24)
    }

    // MARK: - Save

    private var saveBar: some View {
        VStack(spacing: 10) {
            Button(action: record) {
                Text(viewModel.confirmLabel).frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.solid))
            .accessibilityIdentifier("sale.sheet.confirm")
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
    private func refusal(of field: SaleFormViewModel.Field) -> FieldRefusal {
        FieldRefusal(
            isMarked: viewModel.refusedFields.contains(field),
            sentence: isLargest && viewModel.refusal?.first == field ? viewModel.refusalSentence : nil
        )
    }

    // MARK: - The plain fields

    /// - Parameter label: what the field *is*, for VoiceOver. Separate from
    ///   the prompt on purpose: "eBay, Reverb, a friend…" is a hint, and it's
    ///   the only thing someone would hear without this.
    /// - Parameter axis: vertical for the note, as in the item form.
    private func plainTextField(
        _ prompt: String,
        label: String,
        text: Binding<String>,
        axis: Axis = .horizontal,
        focus: FocusState<Bool>.Binding? = nil
    ) -> some View {
        TextField(prompt, text: text, prompt: FieldStyle.prompt(prompt, theme), axis: axis)
            .autocorrectionDisabled()
            .accessibilityLabel(label)
            .fieldStyle(text.wrappedValue, hint: prompt, focus: focus)
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            SaleFormView(
                viewModel: SaleFormViewModel(mode: .mark, prefill: nil, currentValueCents: 120_000),
                confirm: { _ in nil },
                cancel: {}
            )
        }
        .environment(\.theme, .dark)
        .preferredColorScheme(.dark)
}

import SwiftData
import SwiftUI

/// The sheet + opens on Plans: the wishes with no plan yet, and a tap starts one.
/// With none left it offers to add a wish.
struct PlanStartView: View {
    @State private var viewModel: PlanStartViewModel
    @State private var scroll = HeaderScroll()
    private let addWish: () -> Void
    private let onStarted: (UUID) -> Void

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss

    /// - Parameter onStarted: called with the wish's id just before the sheet
    ///   closes.
    init(viewModel: PlanStartViewModel, addWish: @escaping () -> Void, onStarted: @escaping (UUID) -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.addWish = addWish
        self.onStarted = onStarted
    }

    private var isLargest: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        VStack(spacing: 0) {
            if !isLargest { header }
            ScrollView {
                VStack(spacing: 0) {
                    if isLargest { header }
                    if let choices = viewModel.choices {
                        Group {
                            if choices.isEmpty { noneLeft } else { rows(choices) }
                        }
                        .padding(EdgeInsets(
                            top: 4, leading: theme.metrics.gutter, bottom: 24, trailing: theme.metrics.gutter
                        ))
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, distance in
                scroll.distance = distance
            }
            if let sentence = viewModel.refusalSentence {
                SaveCaption(text: sentence, isRejected: true)
                    .padding(.top, 14)
                    .padding(.bottom, 10)
            }
        }
        .background(theme.colors.raise, ignoresSafeAreaEdges: .all)
        .presentationDetents([.medium, .large])
        .onAppear(perform: viewModel.load)
        .onChange(of: viewModel.changes) { viewModel.load() }
    }

    private var header: some View {
        ItemFormHeader(title: SellPlanCopy.startTitle, scroll: scroll) { dismiss() }
    }

    private func rows(_ choices: [PlanStartViewModel.Choice]) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(choices) { choice in
                Button { start(choice) } label: {
                    row(choice, isLast: choice.id == choices.last?.id)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func row(_ choice: PlanStartViewModel.Choice, isLast: Bool) -> some View {
        RuledRow(number: nil, isLast: isLast, isSlim: true) {
            StackingRow(spacing: theme.metrics.rowGap) {
                VStack(alignment: .leading, spacing: 1) {
                    RowName(choice.name)
                    Text(choice.howSoon.summary)
                        .font(theme.typography.italic)
                        .foregroundStyle(theme.colors.muted)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(choice.cost)
                    .serif(.rowFigure)
                    .foregroundStyle(theme.colors.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .accessibilityLabel("Estimated cost \(choice.cost)")
                    .layoutPriority(1)
            }
        }
    }

    private var noneLeft: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(SellPlanCopy.startNeedsAWish)
                .font(theme.typography.body)
                .foregroundStyle(theme.colors.muted)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: addWish) {
                Text(SellPlanCopy.addWish).frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.solid))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func start(_ choice: PlanStartViewModel.Choice) {
        guard let id = viewModel.start(choice.id) else { return }
        onStarted(id)
        dismiss()
    }
}

#Preview {
    let container = try! ModelContainer(
        for: TroveSchema.combinedSchema,
        configurations: ModelConfiguration(schema: TroveSchema.combinedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    )
    let context = container.mainContext
    context.insert(WishlistItem(name: "Leica Summicron 35mm f/2 (v4)", estimatedCostCents: 240_000, desireToOwn: 3))
    context.insert(WishlistItem(name: "Vox AC15 Custom", estimatedCostCents: 105_000))

    return PlanStartView(
        viewModel: PlanStartViewModel(library: CollectionLibrary(modelContext: context), modelContext: context),
        addWish: {}, onStarted: { _ in }
    )
    .modelContainer(container)
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}

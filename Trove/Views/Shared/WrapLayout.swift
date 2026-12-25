import SwiftUI

/// Places its children left to right and starts a new line when one doesn't
/// fit (`025` plan §3). A child wider than a whole line is offered the line's
/// width, so its own text wraps.
///
/// Asked for no particular width, as a sideways scroll asks, it stays on one
/// line.
struct WrapLayout: Layout {
    /// Between children, and between lines.
    var spacing: CGFloat = 8

    /// A view is placed on whole pixels, which can take a fraction of a point
    /// off the width it asked for. That must not start a new line.
    private let rounding: CGFloat = 0.5

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let lines = lines(within: proposal.width ?? .infinity, subviews: subviews)
        return CGSize(
            width: lines.map(\.width).max() ?? 0,
            height: lines.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, lines.count - 1))
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for line in lines(within: proposal.width ?? .infinity, subviews: subviews) {
            var x = bounds.minX
            for child in line.children {
                child.view.place(
                    at: CGPoint(x: x, y: y + line.height / 2),
                    anchor: .leading,
                    proposal: child.proposal
                )
                x += child.size.width + spacing
            }
            y += line.height + spacing
        }
    }

    /// Beside another text, on its first child's line. By itself a layout takes
    /// the highest baseline among its children, which can be a small mark's.
    func explicitAlignment(
        of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
    ) -> CGFloat? {
        guard guide == .firstTextBaseline,
              let line = lines(within: proposal.width ?? .infinity, subviews: subviews).first,
              let child = line.children.first
        else { return nil }
        let top = bounds.minY + (line.height - child.size.height) / 2
        return top + child.view.dimensions(in: child.proposal)[.firstTextBaseline]
    }

    private struct Child {
        let view: LayoutSubview
        let proposal: ProposedViewSize
        let size: CGSize
    }

    private struct Line {
        var children: [Child]
        var width: CGFloat
        var height: CGFloat
    }

    private func lines(within width: CGFloat, subviews: Subviews) -> [Line] {
        var lines: [Line] = []
        for view in subviews {
            var proposal = ProposedViewSize.unspecified
            var size = view.sizeThatFits(proposal)
            if size.width > width + rounding {
                proposal = ProposedViewSize(width: width, height: nil)
                size = view.sizeThatFits(proposal)
            }
            let child = Child(view: view, proposal: proposal, size: size)

            if let last = lines.last, last.width + spacing + size.width <= width + rounding {
                lines[lines.count - 1].children.append(child)
                lines[lines.count - 1].width += spacing + size.width
                lines[lines.count - 1].height = max(last.height, size.height)
            } else {
                lines.append(Line(children: [child], width: size.width, height: size.height))
            }
        }
        return lines
    }
}

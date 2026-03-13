import SwiftUI

struct WorkflowRunRow: View {
    let run: WorkflowRun

    var body: some View {
        Button(action: openInBrowser) {
            HStack(spacing: 10) {
                statusIcon
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(run.name)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        branchBadge
                        Text(run.createdAt.relativeString)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                if run.isInProgress {
                    ProgressView()
                        .scaleEffect(0.5)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(Color.clear)
        .onHover { hovering in
            if hovering {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }

    private var statusIcon: some View {
        Group {
            if run.isInProgress {
                Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                    .foregroundColor(.orange)
            } else if run.isSuccess {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            } else if run.isFailed {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.red)
            } else {
                Image(systemName: "minus.circle.fill")
                    .foregroundColor(.gray)
            }
        }
        .font(.system(size: 16))
    }

    private var branchBadge: some View {
        Text(run.headBranch)
            .font(.caption2)
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .background(Color.secondary.opacity(0.15))
            .cornerRadius(4)
            .lineLimit(1)
    }

    private func openInBrowser() {
        NSWorkspace.shared.open(run.htmlUrl)
    }
}

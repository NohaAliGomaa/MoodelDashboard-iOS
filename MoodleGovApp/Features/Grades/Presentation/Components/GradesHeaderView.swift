import SwiftUI

struct GradesHeaderView: View {
    let data: GradesScreenData?

    private var overallPerformance: Int {
        data?.overallPerformance ?? 0
    }

    private var completedCount: Int {
        data?.completedCount ?? 0
    }

    private var certificatesCount: Int {
        data?.certificatesCount ?? 0
    }

    private var pendingCount: Int {
        data?.pendingCount ?? 0
    }

    var body: some View {
        ZStack(alignment: .top) {
            SPAHeaderBackground()
                .ignoresSafeArea(edges: .top)

            VStack(spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Grades")
                            .font(SPFont.headingL())
                            .foregroundColor(.white)

                        Text("Assessment performance")
                            .font(SPFont.bodySecondary())
                            .foregroundColor(.white.opacity(0.75))
                    }

                    Spacer()

                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.15))
                        .clipShape(Circle())
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)

                VStack(spacing: 10) {
                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text("\(overallPerformance)%")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(.white)

                        Text("Overall Performance")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.75))

                        Spacer()
                    }

                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.white.opacity(0.16))
                                .frame(height: 6)

                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.white)
                                .frame(width: geometry.size.width * CGFloat(min(max(overallPerformance, 0), 100)) / 100, height: 6)
                        }
                    }
                    .frame(height: 6)
                }
                .padding(.horizontal, 20)

                HStack(spacing: 0) {
                    GradeStat(value: completedCount, title: "Completed")
                    GradeStat(value: certificatesCount, title: "Certificates")
                    GradeStat(value: pendingCount, title: "Pending")
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.12))
                )
                .padding(.horizontal, 20)
                .padding(.bottom, 22)
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(.rect(bottomLeadingRadius: 24, bottomTrailingRadius: 24))
        .shadow(color: .black.opacity(0.15), radius: 10, y: 5)
    }
}

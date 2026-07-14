import SwiftUI

// MARK: - Static mock notifications (header bell menu only)

//private var staticMockMenuNotifications: [AppNotification] = [
//    AppNotification(id: 801, title: "Assignment Due Reminder", message: nil, type: "assignment_due_reminder", read: false, createdAt: "2024-10-22", url: nil),
//    AppNotification(id: 802, title: "Training Session Tomorrow", message: nil, type: "event_reminder",          read: true,  createdAt: "2024-10-22", url: nil)
//]

// MARK: - Header

struct DashboardHeaderView: View {
    @ObservedObject var vm: DashboardViewModel
    let unreadCount: Int
    let progress: Int
    let notifications: [ScheduleEvent]
    @State private var hideBadge = false

    var body: some View {
        ZStack(alignment: .top) {
            SPAHeaderBackground().ignoresSafeArea(edges: .top)

            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    AsyncImage(url: URL(string: vm.user?.profileImageUrl ?? "")) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        Image("Avatar")
                            .resizable()
                            .scaledToFill()
                    }
                    .frame(width: 48, height: 48)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text("My Training")
                            .font(SPFont.headingL()).foregroundColor(.white)
                        Text("Participant Dashboard")
                            .font(SPFont.bodySecondary()).foregroundColor(.white.opacity(0.75))
                    }

                    Spacer()

                    NavigationLink {
                        NotificationsView(viewModel: AppAssembly.shared.makeNotificationsViewModel())
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Circle()
                                .fill(Color.white.opacity(0.15))
                                .frame(width: 36, height: 36)
                                .overlay {
                                    Image(systemName: "bell.fill")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.white)
                                }
                            if unreadCount > 0 {
                                Text("\(unreadCount)")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 16, height: 16)
                                    .background(Color.red)
                                    .clipShape(Circle())
                                    .offset(x: 4, y: -4)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)

                VStack(spacing: 6) {
                    HStack {
                        Text("OVERALL PROGRESS")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.75))
                        Spacer()
                        Text("\(progress)%")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.75))
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.15)).frame(height: 4)
                            RoundedRectangle(cornerRadius: 3).fill(Color.white)
                                .frame(width: geo.size.width * CGFloat(progress) / 100, height: 4)
                        }
                    }
                    .frame(height: 4)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.12)))
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(.rect(bottomLeadingRadius: 24, bottomTrailingRadius: 24))
        .shadow(color: .black.opacity(0.15), radius: 10, y: 5)
    }

    private func formattedEventDate(_ timestamp: Int) -> String {
        Date(timeIntervalSince1970: TimeInterval(timestamp))
            .formatted(date: .abbreviated, time: .shortened)
    }
}

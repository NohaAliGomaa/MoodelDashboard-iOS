import SwiftUI

struct AttendanceView: View {
    let cmid: Int
    let title: String?

    @StateObject private var vm: AttendanceViewModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage("selected_language") private var selectedLanguage: String = "en"

    init(cmid: Int, title: String? = nil) {
        self.cmid = cmid
        self.title = title
        _vm = StateObject(wrappedValue: AppAssembly.shared.makeAttendanceViewModel(cmid: cmid))
    }

    var body: some View {
        ZStack(alignment: .top) {
            SPAColor.surface.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    header
                    sessionsCard
                    messages
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 34)
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
        .task { await vm.load() }
        .refreshOnReconnect(screenName: "AttendanceActivity") {
            guard !vm.isLoading else {
                print("[Connectivity] reconnect refresh skipped: request already running")
                return
            }
            await vm.load()
        }
        .overlay { if vm.isLoading || vm.isSubmitting { SPALoadingOverlay() } }
        .environment(\.locale, Locale(identifier: selectedLanguage))
        .environment(\.layoutDirection, selectedLanguage == "ar" ? .rightToLeft : .leftToRight)
    }

    private var header: some View {
        ZStack(alignment: .topLeading) {
            SPAHeaderBackground().ignoresSafeArea(edges: .top)

            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: selectedLanguage == "ar" ? "chevron.right" : "chevron.left")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.white.opacity(0.14))
                            .clipShape(Circle())
                    }
                    Spacer()
                    Text(String(localized: "Attendance"))
                        .font(SPFont.label())
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.16))
                        .clipShape(Capsule())
                }
                .padding(.top, 10)

                VStack(alignment: .leading, spacing: 9) {
                    if let module = vm.lesson?.moduleTitle.nilIfEmpty {
                        Text(String(localized: String.LocalizationValue(module)))
                            .font(SPFont.labelCategory())
                            .foregroundColor(.white.opacity(0.68))
                    }

                    Text(vm.lesson?.activityTitle.nilIfEmpty ?? title ?? String(localized: "Attendance"))
                        .font(SPFont.headingXL())
                        .foregroundColor(.white)
                        .lineLimit(3)
                }

                HStack(spacing: 14) {
                    Label("\(vm.attendance?.sessions.count ?? 0) \(String(localized: "Sessions"))", systemImage: "calendar.badge.clock")
                    if let progress = vm.lesson?.moduleProgressPercent {
                        Label("\(progress)%", systemImage: "chart.line.uptrend.xyaxis")
                    }
                }
                .font(SPFont.bodySecondary())
                .foregroundColor(.white.opacity(0.82))
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 30)
        }
        .clipShape(.rect(bottomLeadingRadius: 28, bottomTrailingRadius: 28))
        .padding(.horizontal, -20)
    }

    private var sessionsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(String(localized: "Attendance Sessions"))
                    .font(SPFont.headingL())
                    .foregroundColor(SPAColor.textPrimary)
                Spacer()
            }

            if let attendance = vm.attendance, !attendance.sessions.isEmpty {
                VStack(spacing: 12) {
                    ForEach(attendance.sessions) { session in
                        sessionRow(session)
                    }
                }
            } else if let error = vm.errorMessage {
                Text(error)
                    .font(SPFont.bodySecondary())
                    .foregroundColor(.red)
            } else {
                Text(String(localized: "No attendance sessions available."))
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
            }
        }
        .padding(18)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
    }

    private func sessionRow(_ session: AttendanceSession) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { vm.select(session) } label: {
                HStack(spacing: 13) {
                    Circle()
                        .fill(SPAColor.navyMid.opacity(0.10))
                        .frame(width: 42, height: 42)
                        .overlay(Image(systemName: "person.crop.circle.badge.checkmark").foregroundColor(SPAColor.navyMid))

                    VStack(alignment: .leading, spacing: 5) {
                        Text(session.cleanDescription)
                            .font(SPFont.titleCard())
                            .foregroundColor(SPAColor.textPrimary)
                            .lineLimit(2)

                        Text(session.formattedDate)
                            .font(SPFont.label())
                            .foregroundColor(SPAColor.textSecondary)
                    }

                    Spacer()

                    statusBadge(for: session)

                    Image(systemName: "chevron.down")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SPAColor.textSecondary)
                        .rotationEffect(.degrees(vm.selectedSessionId == session.id ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if vm.selectedSessionId == session.id {
                if session.hasAttendanceValue {
                    alreadyMarkedNotice(for: session)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                } else {
                    HStack(spacing: 12) {
                        if let present = vm.presentStatus {
                            actionButton(title: String(localized: "Attend"), icon: "checkmark.circle.fill", status: present, filled: true)
                        }
                        if let excused = vm.excusedStatus {
                            actionButton(title: String(localized: "Excuse"), icon: "clock.badge.exclamationmark.fill", status: excused, filled: false)
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
        .padding(14)
        .background(SPAColor.surface)
        .cornerRadius(18)
    }

    private func alreadyMarkedNotice(for session: AttendanceSession) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .foregroundColor(SPAColor.success)
            Text(session.statusDisplayText(statuses: vm.attendance?.statuses) ?? String(localized: "Attendance already marked."))
                .font(SPFont.bodySecondary())
                .foregroundColor(SPAColor.textPrimary)
            Spacer()
        }
        .padding(12)
        .background(SPAColor.success.opacity(0.08))
        .cornerRadius(14)
    }

    private func actionButton(title: String, icon: String, status: AttendanceStatus, filled: Bool) -> some View {
        Button { Task { await vm.submit(status: status) } } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
            }
            .font(SPFont.label())
            .foregroundColor(filled ? .white : SPAColor.navyMid)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(filled ? SPAColor.gold : SPAColor.navyMid.opacity(0.08))
            .cornerRadius(14)
        }
        .buttonStyle(.plain)
        .disabled(vm.isSubmitting)
    }

    @ViewBuilder
    private func statusBadge(for session: AttendanceSession) -> some View {
        if session.hasAttendanceValue {
            Text(session.statusDisplayText(statuses: vm.attendance?.statuses) ?? String(localized: "Marked"))
                .font(SPFont.label())
                .foregroundColor(SPAColor.success)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(SPAColor.success.opacity(0.10))
                .clipShape(Capsule())
        } else {
            Text(String(localized: "Not marked"))
                .font(SPFont.label())
                .foregroundColor(SPAColor.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(SPAColor.textSecondary.opacity(0.10))
                .clipShape(Capsule())
        }
    }

    @ViewBuilder
    private var messages: some View {
        if let message = vm.successMessage {
            messageCard(message, color: SPAColor.success, icon: "checkmark.circle.fill")
        } else if let error = vm.errorMessage, vm.attendance != nil {
            messageCard(error, color: .red, icon: "exclamationmark.triangle.fill")
        }
    }

    private func messageCard(_ text: String, color: Color, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(color)
            Text(text)
                .font(SPFont.bodySecondary())
                .foregroundColor(SPAColor.textPrimary)
            Spacer()
        }
        .padding(14)
        .background(color.opacity(0.08))
        .cornerRadius(16)
    }
}

extension AttendanceSession {
    var hasAttendanceValue: Bool {
        if userStatusSet == true { return true }
        if let userStatus { return userStatus > 0 }
        return false
    }

    func statusDisplayText(statuses: [AttendanceStatus]?) -> String? {
        guard let userStatus else { return nil }
        return statuses?.first(where: { Int($0.id) == userStatus })?.description
            ?? statuses?.first(where: { Int($0.id) == userStatus })?.acronym
    }

    var cleanDescription: String {
        let raw = description ?? ""
        let withoutTags = raw.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        let decoded = withoutTags
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;", with: "&")
        return decoded.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty ?? String(localized: "Attendance Session")
    }

    var formattedDate: String {
        guard let value = sessdate, let ts = TimeInterval(value), ts > 0 else { return String(localized: "No date") }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: Date(timeIntervalSince1970: ts))
    }
}

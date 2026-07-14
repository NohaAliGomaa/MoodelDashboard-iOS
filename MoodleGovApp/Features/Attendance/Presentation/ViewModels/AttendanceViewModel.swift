import Foundation
import Combine
import SwiftUI

@MainActor
public final class AttendanceViewModel: ObservableObject {
    @Published var lesson: Lesson?
    @Published var attendance: AttendanceActivity?
    @Published var selectedSessionId: String?
    @Published var isLoading = false
    @Published var isSubmitting = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    let cmid: Int
    private let repository: AttendanceRepositoryProtocol

    init(cmid: Int, repository: AttendanceRepositoryProtocol) {
        self.cmid = cmid
        self.repository = repository
    }

    var selectedSession: AttendanceSession? {
        guard let selectedSessionId else { return nil }
        return attendance?.sessions.first { $0.id == selectedSessionId }
    }

    var presentStatus: AttendanceStatus? {
        attendance?.statuses.first { ($0.acronym ?? "").uppercased() == "P" }
        ?? attendance?.statuses.first { ($0.description ?? "").localizedCaseInsensitiveContains("present") }
    }

    var excusedStatus: AttendanceStatus? {
        attendance?.statuses.first { ($0.acronym ?? "").uppercased() == "E" }
        ?? attendance?.statuses.first { ($0.description ?? "").localizedCaseInsensitiveContains("excused") }
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        switch await repository.getAttendance(cmid: cmid) {
        case .success(let lesson):
            self.lesson = lesson
            decodeNativeAttendance(from: lesson.nativePayload)
        case .failure(let error):
            errorMessage = error.localizedDescription
        case .loading:
            break
        }
    }

    func select(_ session: AttendanceSession) {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            selectedSessionId = selectedSessionId == session.id ? nil : session.id
            successMessage = nil
            errorMessage = nil
        }
    }

    func submit(status: AttendanceStatus) async {
        guard let session = selectedSession else { return }
        isSubmitting = true
        errorMessage = nil
        successMessage = nil
        defer { isSubmitting = false }

        switch await repository.takeAttendance(cmid: cmid, sessionId: session.id, statusId: status.id) {
        case .success(let result):
            if result.success == false || result.status == false {
                errorMessage = result.message ?? result.result ?? String(localized: "Could not save attendance.")
            } else {
                successMessage = result.message ?? String(localized: "Attendance saved successfully.")
                await load()
            }
        case .failure(let error):
            errorMessage = error.localizedDescription
        case .loading:
            break
        }
    }

    private func decodeNativeAttendance(from payload: String?) {
        guard let payload, let data = payload.data(using: .utf8) else {
            attendance = nil
            errorMessage = String(localized: "Attendance data is missing.")
            return
        }

        do {
            attendance = try JSONDecoder().decode(AttendanceActivity.self, from: data)
            if selectedSessionId == nil { selectedSessionId = attendance?.sessions.first?.id }
        } catch {
            attendance = nil
            errorMessage = String(localized: "Failed to read attendance sessions.")
        }
    }
}

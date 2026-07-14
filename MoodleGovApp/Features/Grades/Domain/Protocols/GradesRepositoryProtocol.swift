import Foundation

protocol GradesRepositoryProtocol {
    func getGradesScreenData() async -> AppResult<GradesScreenData>
}

import Foundation
import Security

extension String { var urlEncoded: String { addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? self } }

extension AppResult {
    func map<U>(_ transform: (T) -> U) -> AppResult<U> {
        switch self { case .success(let value): return .success(transform(value)); case .failure(let e): return .failure(e); case .loading: return .loading }
    }
    func asVoid() -> AppResult<Void> {
        switch self { case .success: return .success(()); case .failure(let e): return .failure(e); case .loading: return .loading }
    }
}

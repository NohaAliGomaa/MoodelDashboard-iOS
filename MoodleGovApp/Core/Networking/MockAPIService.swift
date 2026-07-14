import Foundation

// The app is now wired to the real govlms_mobile API. This alias keeps any
// preview/debug factory references compiling without maintaining a second
// mock implementation for the rewritten APIServiceProtocol.
typealias MockAPIService = RealAPIService

import SwiftUI

struct GradesView: View {

    @StateObject var vm: GradesViewModel
    @StateObject var pvm: ProfileViewModel

    var body: some View {
        
        ScrollView(showsIndicators: false) {
            GradesHeaderView(data: vm.data)
            VStack(spacing: 20) {

                if let errorMessage = vm.errorMessage, vm.data == nil {
                    // Show error only when there is no data at all yet.
                    Text(errorMessage)
                        .font(.system(size: 14))
                        .foregroundColor(.red.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                }

                GradeFilterTabs(selected: $vm.selectedFilter)

                AssessmentResultsSection(assessments: vm.filteredAssessments)

                CompletedProgramsSection(certificates: pvm.certificates, profileVM: pvm)

                Spacer(minLength: 80)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
        }
        .background(SPAColor.surface.ignoresSafeArea())
        .task {
            // Load both in parallel so neither blocks the other.
            async let gradesLoad: Void = vm.load()
            async let profileLoad: Void = pvm.loadProfile()
            _ = await (gradesLoad, profileLoad)
        }
        .refreshOnReconnect(screenName: "Grades") {
            guard !vm.isLoading, !pvm.isLoading else {
                print("[Connectivity] reconnect refresh skipped: request already running")
                return
            }
            async let gradesLoad: Void = vm.load()
            async let profileLoad: Void = pvm.loadProfile()
            _ = await (gradesLoad, profileLoad)
        }
        .overlay {
            if vm.isLoading {
                SPALoadingOverlay()
            }
        }
    }
}

import SwiftUI

struct AssessmentResultsSection: View {
    let assessments: [AssessmentResult]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GradesSectionHeader(title: "Assessment Results")

            if assessments.isEmpty {
                SPAEmptyView(
                    iconName: "doc.text.magnifyingglass",
                    title: "No Assessments Found",
                    message: "There are no assessment results for this filter."
                )
            } else {
                VStack(spacing: 14) {
                    ForEach(assessments) { assessment in
                        AssessmentCard(item: assessment)
                    }
                }
            }
        }
    }
}

struct CompletedProgramsSection: View {
    let certificates: [UserCertificate]
    @ObservedObject var profileVM: ProfileViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GradesSectionHeader(title: "Completed Programs")

            if certificates.isEmpty {
                SPAEmptyView(
                    iconName: "rosette",
                    title: "No Certificates Found",
                    message: "Completed program certificates will appear here."
                )
            } else {
                VStack(spacing: 12) {
                    ForEach(certificates) { certificate in
                        CertificateProgramCard(certificate: certificate, profileVM: profileVM)
                    }
                }
            }
        }
    }
}

private struct GradesSectionHeader: View {
    let title: LocalizedStringKey

    var body: some View {
        Text(title)
            .font(.system(size: 19, weight: .bold))
            .foregroundColor(SPAColor.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

import SwiftUI

struct ProfileCertificatesSection: View {
    let certificates: [UserCertificate]
    let profileVM: ProfileViewModel

    private var visibleCertificates: [UserCertificate?] {
        if certificates.isEmpty { return [nil] }
        return certificates.prefix(3).map(Optional.some)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Certificates", showViewAll: certificates.count > 3)

            ForEach(Array(visibleCertificates.enumerated()), id: \.offset) { _, certificate in
                CertificateCard(certificate: certificate, profileVM: profileVM)
            }
        }
    }
}

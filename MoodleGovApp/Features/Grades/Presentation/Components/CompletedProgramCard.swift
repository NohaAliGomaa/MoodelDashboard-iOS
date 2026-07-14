import SwiftUI

struct CompletedProgramCard: View {

    let program: CompletedProgram

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                AsyncImage(url: URL(string: program.imageUrl ?? "")) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Image("crime").resizable().scaledToFill()
                }
                .frame(height: 140)
                .clipped()

                Circle()
                    .fill(Color.green)
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: "checkmark")
                            .foregroundColor(.white)
                            .font(.system(size: 18, weight: .bold))
                    )
                    .padding(12)

                VStack {
                    Spacer()

                    HStack {
                        Text(program.title)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)

                        Spacer()
                    }
                    .padding(16)
                    .background(Color.black.opacity(0.55))
                }
            }

            VStack(spacing: 12) {
                HStack {
                    Image(systemName: "person.fill")
                    Text(program.instructor ?? "N/A")
                    Spacer()
                }

                HStack {
                    Image(systemName: "calendar")
                    Text(program.completedDate ?? "N/A")

                    Spacer()

                    Text("Final: \(program.finalGrade ?? 0)%")
                }

                Divider()

                Button {
                    if let urlString = program.certificateUrl,
                       let url = URL(string: urlString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    HStack {
                        Image(systemName: program.isCertificateAvailable ? "rosette" : "clock.fill")
                        Text(program.isCertificateAvailable ? "View Certificate" : "Certificate Pending")
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(program.isCertificateAvailable ? .white : SPAColor.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(program.isCertificateAvailable ? SPAColor.gold : Color(.systemGray5))
                    .cornerRadius(14)
                }
                .disabled(!program.isCertificateAvailable)
            }
            .font(.system(size: 13))
            .foregroundColor(SPAColor.textSecondary)
            .padding(16)
            .background(Color.white)
        }
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.06), radius: 6, y: 3)
    }
}

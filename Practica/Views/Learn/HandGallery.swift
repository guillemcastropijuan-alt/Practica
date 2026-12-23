#if DEBUG
import SwiftUI

/// Solo para las capturas: posturas difíciles congeladas y la lámina de perfil
struct HandGallery: View {
    private let scale = HandClip("Escala", right: "do4:1:1 re4:1:2 mi4:1:3 fa4:1:1 sol4:1:2 la4:1:3 si4:1:4 do5:1:5")
    private let octave = HandClip("Octava", right: "do4+do5:2:1+5 re4+fa#4+la4:2:1+2+4")
    private let minor = HandClip("Negras", left: "do3+mib3+sol3:2:5+3+1 sib2+re3+fa3+sib3:2:5+3+2+1")

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                pose(scale, 2.0)
                pose(scale, 2.7)
                pose(scale, 3.0)
                pose(scale, 3.7)
                pose(octave, 0.2)
                pose(octave, 2.2)
                pose(minor, 0.2)
                pose(minor, 2.2)
            }
            PostureCard()
        }
        .padding(8)
    }

    private func pose(_ clip: HandClip, _ beat: Double) -> some View {
        HandStage(clip: clip, beat: beat, height: 140, showFalling: false).clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
#endif

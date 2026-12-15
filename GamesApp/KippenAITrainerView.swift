import SwiftUI
import PhotosUI
import UIKit

// MARK: - Offline AI Trainer Scherm (bereikbaar via Instellingen)

struct KippenAITrainerView: View {
    private let trainableCards: [KippenCardType] = [
        .hen, .kuiken, .haan, .ei1, .ei2, .ei3, .kloek, .ziekeKip, .dierenarts
    ]

    @State private var refreshTick: Int = 0
    @State private var cameraTargetCard: KippenCardType? = nil
    @State private var libraryTargetCard: KippenCardType? = nil
    @State private var photoPickerItem: PhotosPickerItem? = nil
    @State private var showFullHokTrainer: Bool = false
    @State private var statusBanner: String? = nil
    @State private var isProcessing: Bool = false
    @State private var showResetAllAlert: Bool = false

    private var totalSamples: Int {
        _ = refreshTick
        return KippenOfflineAI.shared.learnedSampleCount
    }

    private var trainedTypesCount: Int {
        _ = refreshTick
        return KippenOfflineAI.shared.learnedCardTypesCount
    }

    var body: some View {
        List {
            // 1. Overzicht & voortgang
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.purple.opacity(0.16))
                                .frame(width: 46, height: 46)
                            Image(systemName: "brain.head.profile")
                                .font(.system(size: 22))
                                .foregroundColor(.purple)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(trainedTypesCount) van \(trainableCards.count) kaartsoorten getraind")
                                .font(.headline)
                            Text("Totaal \(totalSamples) voorbeelden lokaal op je iPhone")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    ProgressView(value: Double(trainedTypesCount), total: Double(trainableCards.count))
                        .tint(.purple)

                    Text("Alles draait 100% offline op Apple Vision Neural Engine. Je kunt zowel per losse kaart scannen als een heel 4×3 kippenhok tegelijk trainen — én hij leert tijdens elk potje automatisch bij wanneer je een foutje aanpast!")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)

                Button(action: {
                    HapticManager.shared.light()
                    showFullHokTrainer = true
                }) {
                    HStack(spacing: 12) {
                        Image(systemName: "camera.viewfinder")
                            .font(.title3)
                            .foregroundColor(.white)
                            .frame(width: 38, height: 38)
                            .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Train 12 kaarten tegelijk (4×3 hok)")
                                .font(.subheadline).fontWeight(.bold)
                                .foregroundColor(.primary)
                            Text("Maak 1 foto van een heel hok, corrigeer & sla op")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }

            if let msg = statusBanner {
                Section {
                    HStack(spacing: 8) {
                        if isProcessing {
                            ProgressView().scaleEffect(0.8)
                        } else {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                        }
                        Text(msg)
                            .font(.caption)
                            .foregroundColor(.primary)
                    }
                }
            }

            // 2. Per kaartsoort trainen
            Section(
                header: Text("Train per kaartsoort (aanbevolen: 2–3 foto's per kaart)"),
                footer: Text("Tip: leg één kaart los op tafel en maak een foto. Vision snijdt de kaart automatisch uit en slaat alleen de AI-vingerafdruk op (geen foto's).")
            ) {
                ForEach(trainableCards) { card in
                    let count = sampleCount(for: card)
                    HStack(spacing: 12) {
                        Text(card.emoji)
                            .font(.system(size: card == .ei3 ? 17 : 24))
                            .frame(width: 40, height: 40)
                            .background(card.tint.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(card.rawValue)
                                    .font(.subheadline).fontWeight(.bold)
                                if count >= 2 {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                }
                            }
                            Text(count == 0 ? "Nog niet getraind (kleur/OCR actief)" : "\(count) \(count == 1 ? "voorbeeld" : "voorbeelden") geleerd")
                                .font(.caption2)
                                .foregroundColor(count == 0 ? .secondary : .purple)
                        }

                        Spacer()

                        // Losse kaart fotograferen
                        Button(action: {
                            HapticManager.shared.light()
                            cameraTargetCard = card
                        }) {
                            Image(systemName: "camera.fill")
                                .font(.subheadline)
                                .foregroundColor(.white)
                                .frame(width: 34, height: 34)
                                .background(Color.purple)
                                .clipShape(RoundedRectangle(cornerRadius: 9))
                        }
                        .buttonStyle(.plain)

                        // Uit fotobibliotheek kiezen
                        PhotosPicker(
                            selection: Binding(
                                get: { libraryTargetCard == card ? photoPickerItem : nil },
                                set: { newItem in
                                    libraryTargetCard = card
                                    photoPickerItem = newItem
                                }
                            ),
                            matching: .images
                        ) {
                            Image(systemName: "photo")
                                .font(.subheadline)
                                .foregroundColor(.purple)
                                .frame(width: 34, height: 34)
                                .background(Color.purple.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 9))
                        }
                        .buttonStyle(.plain)

                        if count > 0 {
                            Button(action: {
                                HapticManager.shared.light()
                                KippenOfflineAI.shared.resetCard(card)
                                refreshTick += 1
                                statusBanner = "Voorbeelden van \(card.rawValue) gewist."
                            }) {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundColor(.red.opacity(0.8))
                                    .frame(width: 28, height: 34)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            if totalSamples > 0 {
                Section {
                    Button(role: .destructive, action: { showResetAllAlert = true }) {
                        HStack {
                            Image(systemName: "trash.fill")
                            Text("Alle geleerde AI-voorbeelden wissen")
                        }
                    }
                }
            }
        }
        .navigationTitle("Kippen Schikken AI Trainen")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: Binding(
            get: { cameraTargetCard != nil },
            set: { if !$0 { cameraTargetCard = nil } }
        )) {
            if let card = cameraTargetCard {
                KippenCameraPicker { image in
                    trainSingle(image: image, card: card)
                }
            }
        }
        .sheet(isPresented: $showFullHokTrainer, onDismiss: {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                refreshTick += 1
            }
        }) {
            KippenHokScannerSheet(playerName: "AI-Training") { _ in
                statusBanner = "✨ 4×3 kippenhok opgeslagen in Offline AI-geheugen!"
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    refreshTick += 1
                }
            }
        }
        .onChange(of: photoPickerItem) { _, newItem in
            guard let newItem, let card = libraryTargetCard else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    await MainActor.run {
                        trainSingle(image: img, card: card)
                        photoPickerItem = nil
                    }
                }
            }
        }
        .alert("Alle Offline AI-training wissen?", isPresented: $showResetAllAlert) {
            Button("Alles wissen", role: .destructive) {
                KippenOfflineAI.shared.resetLearnedData()
                refreshTick += 1
                statusBanner = "Alle AI-voorbeelden gewist."
            }
            Button("Annuleer", role: .cancel) {}
        } message: {
            Text("De basis kleur- en cijferherkenning blijft altijd werken.")
        }
    }

    private func sampleCount(for card: KippenCardType) -> Int {
        _ = refreshTick
        return KippenOfflineAI.shared.sampleCount(for: card)
    }

    private func trainSingle(image: UIImage, card: KippenCardType) {
        isProcessing = true
        statusBanner = "\(card.rawValue) wordt geleerd..."
        DispatchQueue.global(qos: .userInitiated).async {
            let ok = KippenOfflineAI.shared.learnSingleCard(image: image, card: card)
            DispatchQueue.main.async {
                isProcessing = false
                refreshTick += 1
                if ok {
                    HapticManager.shared.success()
                    let c = KippenOfflineAI.shared.sampleCount(for: card)
                    statusBanner = "✓ \(card.rawValue) geleerd! (Nu \(c) \(c == 1 ? "voorbeeld" : "voorbeelden"))"
                } else {
                    statusBanner = "Kon deze foto niet verwerken — probeer een scherpere foto van de kaart."
                }
            }
        }
    }
}

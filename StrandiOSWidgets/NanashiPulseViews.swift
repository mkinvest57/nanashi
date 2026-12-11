import SwiftUI
import StrandDesign

struct NanashiPulseData {
    let bpm: Int?
    let recovery: Int?
    let effort: Int?
    let isStale: Bool
    let samples: [(time: Date, bpm: Int)]

    var reading: Int? {
        guard !isStale, let bpm, bpm > 0 else { return nil }
        return bpm
    }

    var hasTrace: Bool { reading != nil && samples.count > 1 }
    var hasScores: Bool { recovery != nil || effort != nil }
    var status: LocalizedStringKey {
        if isStale { return "Signal paused" }
        return reading == nil ? "Waiting for signal" : "Live"
    }
}

private enum PulseStyle {
    static let heart = StrandPalette.liquidHeart
    static let foreground = NoopVisualStyle.onInverted
    static let secondary = NoopVisualStyle.onInvertedMuted
    static let traceHeight: CGFloat = 38
    static let numberSize: CGFloat = 44
}

private struct PulseStatus: View {
    let data: NanashiPulseData

    var body: some View {
        let color = data.reading == nil ? PulseStyle.secondary : PulseStyle.heart
        HStack(spacing: NoopMetrics.space1) {
            Image(systemName: data.reading != nil ? "circle.fill" : "pause.fill")
                .font(.system(size: NoopMetrics.space2, weight: .bold)).accessibilityHidden(true)
            Text(data.status).font(StrandFont.caption.weight(.semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, NoopMetrics.space2)
        .padding(.vertical, NoopMetrics.space1)
        .background(color.opacity(0.13), in: Capsule())
    }
}

private struct PulseWordmark: View {
    var body: some View {
        HStack(spacing: NoopMetrics.space1) {
            BrandMark(size: NoopMetrics.space5).accessibilityHidden(true)
            Text(verbatim: "Nanashi").font(StrandFont.subhead.weight(.semibold))
        }
        .foregroundStyle(PulseStyle.foreground)
    }
}

private struct PulseReading: View {
    let data: NanashiPulseData
    let size: CGFloat

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: NoopMetrics.space1) {
            Text(verbatim: data.reading.map(String.init) ?? "—")
                .font(StrandFont.number(size, weight: .bold))
                .foregroundStyle(PulseStyle.foreground)
            if data.reading != nil {
                Text("bpm").font(StrandFont.caption.weight(.semibold)).foregroundStyle(PulseStyle.secondary)
            }
        }
        .lineLimit(1).minimumScaleFactor(0.78)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Heart rate"))
        .accessibilityValue(data.reading.map { Text("\($0) beats per minute") } ?? Text(data.status))
        .privacySensitive()
    }
}

/// Draw only received pulse samples. The horizontal axis uses elapsed time; a steady series stays level.
private struct PulseTrace: View {
    let samples: [(time: Date, bpm: Int)]

    var body: some View {
        Canvas { context, size in
            guard let first = samples.first, let last = samples.last else { return }
            let duration = last.time.timeIntervalSince(first.time)
            guard samples.count >= 2, duration > 0, size.width > 8, size.height > 8 else { return }
            let values = samples.map { Double($0.bpm) }
            let low = values.min() ?? 0, high = values.max() ?? low
            let span = max(16, high - low)
            let lower = (high + low - span) / 2
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 4, dy: 5)
            var grid = Path()
            for fraction: CGFloat in [0, 0.5, 1] {
                let y = rect.minY + fraction * rect.height
                grid.move(to: CGPoint(x: rect.minX, y: y))
                grid.addLine(to: CGPoint(x: rect.maxX, y: y))
            }
            context.stroke(grid, with: .color(PulseStyle.secondary.opacity(0.23)),
                           style: StrokeStyle(lineWidth: NoopMetrics.hairlineWidth, dash: [2, 4]))
            var trace = Path()
            var end = CGPoint.zero
            for (index, sample) in samples.enumerated() {
                let elapsed = sample.time.timeIntervalSince(first.time)
                end = CGPoint(x: rect.minX + CGFloat(elapsed / duration) * rect.width,
                              y: rect.maxY - CGFloat((Double(sample.bpm) - lower) / span) * rect.height)
                if index == 0 { trace.move(to: end) } else { trace.addLine(to: end) }
            }
            let color = PulseStyle.heart
            context.stroke(trace, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            context.fill(Path(ellipseIn: CGRect(x: end.x - 3, y: end.y - 3, width: 6, height: 6)), with: .color(color))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Recent heart rate"))
        .accessibilityValue(Text("\(samples.map(\.bpm).min() ?? 0) to \(samples.map(\.bpm).max() ?? 0) beats per minute"))
        .privacySensitive()
    }
}

private struct PulseScores: View {
    let data: NanashiPulseData

    var body: some View {
        HStack(spacing: NoopMetrics.space4) {
            if let value = data.recovery {
                score("Charge", value: value, percent: true, tint: NoopVisualStyle.glassLight)
            }
            if let value = data.effort {
                score("Effort", value: value, percent: false, tint: StrandPalette.effortColor)
            }
        }
    }

    private func score(_ label: LocalizedStringKey, value: Int, percent: Bool, tint: Color) -> some View {
        HStack(spacing: NoopMetrics.space1) {
            ZStack {
                Circle().stroke(tint.opacity(0.24), lineWidth: 2)
                Circle().trim(from: 0, to: CGFloat(min(100, max(0, value))) / 100)
                    .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: NoopMetrics.space3, height: NoopMetrics.space3).accessibilityHidden(true)
            Text(label).font(StrandFont.caption).foregroundStyle(PulseStyle.secondary)
            Group {
                if percent { Text(Double(value) / 100, format: .percent.precision(.fractionLength(0))) }
                else { Text(value, format: .number) }
            }
            .font(StrandFont.caption.weight(.semibold)).monospacedDigit().foregroundStyle(PulseStyle.foreground)
        }
        .accessibilityElement(children: .combine)
        .privacySensitive()
    }
}

struct NanashiPulseBanner: View {
    let data: NanashiPulseData
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .title) private var numberSize = PulseStyle.numberSize

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space2) {
            HStack {
                PulseWordmark()
                Spacer()
                PulseStatus(data: data)
            }
            HStack(alignment: .center, spacing: NoopMetrics.space4) {
                HStack(spacing: NoopMetrics.space2) {
                    PulseGlyph(readingAvailable: data.reading != nil)
                        .accessibilityHidden(true)
                    PulseReading(data: data, size: min(numberSize, 54))
                }
                if data.hasTrace && !typeSize.isAccessibilitySize {
                    Spacer(minLength: 0)
                    PulseTrace(samples: data.samples)
                        .frame(maxWidth: 136).frame(height: PulseStyle.traceHeight)
                }
            }
            if data.hasScores { PulseScores(data: data) }
        }
        .padding(.horizontal, NoopMetrics.space4)
        .padding(.vertical, NoopMetrics.space3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [NoopVisualStyle.invertedSurface, NoopVisualStyle.invertedBorder],
                                   startPoint: .bottomLeading, endPoint: .topTrailing))
        .environment(\.colorScheme, .dark)
    }
}

struct NanashiPulseIslandLeading: View {
    let data: NanashiPulseData
    var body: some View {
        PulseReading(data: data, size: 32)
    }
}

struct NanashiPulseIslandTrailing: View {
    let data: NanashiPulseData
    var body: some View { PulseStatus(data: data) }
}

struct NanashiPulseIslandBottom: View {
    let data: NanashiPulseData
    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space2) {
            if data.hasTrace {
                PulseTrace(samples: data.samples).frame(height: NoopMetrics.space6)
            }
            HStack {
                PulseWordmark()
                Spacer(minLength: NoopMetrics.space2)
                if data.hasScores { PulseScores(data: data) }
            }
        }
    }
}

struct NanashiPulseCompactIcon: View {
    let data: NanashiPulseData
    var body: some View {
        PulseGlyph(readingAvailable: data.reading != nil)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Heart rate"))
            .accessibilityValue(Text(data.status))
    }
}

private struct PulseGlyph: View {
    let readingAvailable: Bool

    var body: some View {
        ZStack {
            if readingAvailable {
                Circle().trim(from: NanashiIdentity.arcStart, to: NanashiIdentity.arcEnd)
                    .stroke(PulseStyle.heart.opacity(0.65),
                            style: StrokeStyle(lineWidth: NoopMetrics.lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            Image(systemName: readingAvailable ? "heart.fill" : "heart.slash")
                .font(StrandFont.caption.weight(.semibold))
                .foregroundStyle(readingAvailable ? PulseStyle.heart : PulseStyle.secondary)
        }
        .frame(width: NoopMetrics.space5, height: NoopMetrics.space5)
        .accessibilityElement(children: .ignore)
    }
}

struct NanashiPulseCompactNumber: View {
    let data: NanashiPulseData
    var body: some View {
        Text(verbatim: data.reading.map(String.init) ?? "—")
            .font(StrandFont.subhead.weight(.bold)).monospacedDigit()
            .foregroundStyle(PulseStyle.foreground).lineLimit(1)
            .accessibilityLabel(data.reading.map { Text("\($0) beats per minute") } ?? Text(data.status))
            .privacySensitive()
    }
}

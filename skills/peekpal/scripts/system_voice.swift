// macOS speech for a shared live line. Pipe mono PCM to the same player as Kokoro.
import AVFoundation

guard let text = readLine(), let language = CommandLine.arguments.last,
      let voice = AVSpeechSynthesisVoice(language: language) else { _exit(1) }
final class Completion: NSObject, AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        _exit(0)
    }
}
let completion = Completion()
let speech = AVSpeechSynthesizer()
speech.delegate = completion
let line = AVSpeechUtterance(string: text)
line.voice = voice
var rate: UInt32 = 0
speech.write(line) { buffer in
    guard let pcm = buffer as? AVAudioPCMBuffer else { _exit(1) }
    let count = Int(pcm.frameLength)
    if count == 0 { _exit(0) }
    guard let samples = pcm.floatChannelData?[0], pcm.format.channelCount == 1 else { _exit(1) }
    if rate == 0 {
        rate = UInt32(pcm.format.sampleRate).littleEndian
        FileHandle.standardOutput.write(Data(bytes: &rate, count: 4))
    }
    let words = (0..<count).map { Int16(clamping: Int(samples[$0] * 32767)).littleEndian }
    words.withUnsafeBytes { FileHandle.standardOutput.write(Data($0)) }
}
RunLoop.main.run(until: Date(timeIntervalSinceNow: 25))
_exit(1)

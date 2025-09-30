import Foundation

final class PDFEquationHeuristics {
    func detectEquationLines(in lines: [String]) -> Set<Int> {
        var indices: Set<Int> = []
        for (index, line) in lines.enumerated() {
            let score = scoreEquation(line)
            if score >= 2 {
                indices.insert(index)
            }
        }
        return indices
    }

    private func scoreEquation(_ line: String) -> Int {
        let symbols = "^_=+/*∑∫≤≥√(){}[]\\"
        let greek = "αβγδεζηθικλμνξοπρστυφχψω"
        var score = 0
        if line.count < 4 { return 0 }
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed == line && line.count > 8 {
            score += 1
        }
        if line.rangeOfCharacter(from: CharacterSet(charactersIn: symbols)) != nil {
            score += 1
        }
        if line.lowercased().rangeOfCharacter(from: CharacterSet(charactersIn: greek)) != nil {
            score += 1
        }
        return score
    }
}

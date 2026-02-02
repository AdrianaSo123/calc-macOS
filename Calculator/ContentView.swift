//
//  ContentView.swift
//  Calculator
//
//  Created by Adriana So on 2/2/26.
//

import SwiftUI
import Combine

enum CalculatorButton: String {
    case zero = "0"
    case one = "1"
    case two = "2"
    case three = "3"
    case four = "4"
    case five = "5"
    case six = "6"
    case seven = "7"
    case eight = "8"
    case nine = "9"
    case add = "+"
    case subtract = "-"
    case multiply = "×"
    case divide = "÷"
    case equal = "="
    case clear = "AC"
    case decimal = "."
    case percent = "%"
    case negative = "+/-"
    
    var buttonColor: Color {
        switch self {
        case .add, .subtract, .multiply, .divide, .equal:
            return .orange
        case .clear, .negative, .percent:
            return Color.gray.opacity(0.6)
        default:
            return Color.gray.opacity(0.3)
        }
    }
}

enum Operation {
    case add, subtract, multiply, divide, none
}

final class CalculatorViewModel: ObservableObject {
    @Published private(set) var display: String = "0"

    private var accumulator: Double?
    private var pendingOperation: Operation = .none

    private var lastOperation: Operation = .none
    private var lastOperand: Double?

    private var startNewNumber: Bool = true
    private var isError: Bool = false

    func tap(_ button: CalculatorButton) {
        if isError, button != .clear {
            return
        }

        switch button {
        case .clear:
            resetAll()

        case .negative:
            toggleSign()

        case .percent:
            percent()

        case .decimal:
            decimal()

        case .add:
            applyOperation(.add)
        case .subtract:
            applyOperation(.subtract)
        case .multiply:
            applyOperation(.multiply)
        case .divide:
            applyOperation(.divide)

        case .equal:
            equals()

        default:
            digit(button.rawValue)
        }
    }

    private func resetAll() {
        display = "0"
        accumulator = nil
        pendingOperation = .none
        lastOperation = .none
        lastOperand = nil
        startNewNumber = true
        isError = false
    }

    private func toggleSign() {
        guard let value = currentValue else { return }
        setDisplayValue(-value)
    }

    private func percent() {
        guard let value = currentValue else { return }
        setDisplayValue(value / 100.0)
    }

    private func decimal() {
        if startNewNumber {
            display = "0."
            startNewNumber = false
            return
        }

        if !display.contains(".") {
            display += "."
        }
    }

    private func digit(_ d: String) {
        if startNewNumber {
            display = d
            startNewNumber = false
            return
        }

        if display == "0" {
            display = d
        } else {
            display += d
        }
    }

    private func applyOperation(_ op: Operation) {
        guard let current = currentValue else { return }

        if accumulator == nil {
            accumulator = current
        } else if !startNewNumber {
            // We have a pending operation AND a new operand typed; compute immediately.
            if let result = compute(lhs: accumulator ?? 0, rhs: current, op: pendingOperation) {
                accumulator = result
                setDisplayValue(result)
            } else {
                setError()
                return
            }
        }

        pendingOperation = op
        startNewNumber = true
    }

    private func equals() {
        guard let current = currentValue else { return }

        // Case 1: We have a pending operation.
        if pendingOperation != .none {
            let rhs: Double

            if startNewNumber {
                // Pressing '=' right after an operator: repeat with the last operand if possible,
                // otherwise use accumulator as rhs (common calculator behavior).
                rhs = lastOperand ?? (accumulator ?? current)
            } else {
                rhs = current
            }

            let lhs = accumulator ?? current
            if let result = compute(lhs: lhs, rhs: rhs, op: pendingOperation) {
                accumulator = result
                setDisplayValue(result)
                lastOperation = pendingOperation
                lastOperand = rhs
                pendingOperation = .none
                startNewNumber = true
            } else {
                setError()
            }
            return
        }

        // Case 2: No pending op, but support repeated '='.
        if lastOperation != .none, let rhs = lastOperand {
            if let result = compute(lhs: current, rhs: rhs, op: lastOperation) {
                accumulator = result
                setDisplayValue(result)
                startNewNumber = true
            } else {
                setError()
            }
        }
    }

    private func compute(lhs: Double, rhs: Double, op: Operation) -> Double? {
        switch op {
        case .add:
            return lhs + rhs
        case .subtract:
            return lhs - rhs
        case .multiply:
            return lhs * rhs
        case .divide:
            if rhs == 0 { return nil }
            return lhs / rhs
        case .none:
            return rhs
        }
    }

    private var currentValue: Double? {
        Double(display)
    }

    private func setError() {
        display = "Error"
        isError = true
        accumulator = nil
        pendingOperation = .none
        startNewNumber = true
    }

    private func setDisplayValue(_ value: Double) {
        display = format(value)
    }

    private func format(_ value: Double) -> String {
        // Keep it simple and stable (no scientific notation for common values).
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.maximumFractionDigits = 10
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }
}

struct ContentView: View {
    @StateObject private var model = CalculatorViewModel()
    
    let buttons: [[CalculatorButton]] = [
        [.clear, .negative, .percent, .divide],
        [.seven, .eight, .nine, .multiply],
        [.four, .five, .six, .subtract],
        [.one, .two, .three, .add],
        [.zero, .decimal, .equal]
    ]
    
    var body: some View {
        let buttonSize = CGSize(width: 70, height: 50)
        let spacing: CGFloat = 8
        let zeroWidth = buttonSize.width * 2 + spacing

        VStack(spacing: spacing) {
            // Display
            HStack {
                Spacer()
                Text(model.display)
                    .font(.system(size: 48, weight: .light))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.horizontal, 20)
            }
            .frame(height: 80)
            .frame(maxWidth: .infinity)
            .background(Color(NSColor.controlBackgroundColor))
            
            // Buttons
            VStack(spacing: spacing) {
                ForEach(buttons, id: \.self) { row in
                    HStack(spacing: spacing) {
                        ForEach(row, id: \.self) { button in
                            Button(action: {
                                model.tap(button)
                            }) {
                                Text(button.rawValue)
                                    .font(.system(size: 24))
                                    .frame(
                                        width: button == .zero ? zeroWidth : buttonSize.width,
                                        height: buttonSize.height
                                    )
                                    .background(button.buttonColor)
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding()
        }
        .frame(width: 320, height: 480)
        .background(Color(NSColor.windowBackgroundColor))
    }
}

#Preview {
    ContentView()
}


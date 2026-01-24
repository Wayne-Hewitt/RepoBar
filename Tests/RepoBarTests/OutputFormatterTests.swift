import Testing
import Foundation
@testable import RepoBarCore

@Suite("Terminal Style Tests", .serialized)
struct TerminalStyleTests {

    @Test("ANSI codes are correct")
    func ansiCodes() {
        #expect(TerminalStyle.red.code == "\u{001B}[31m")
        #expect(TerminalStyle.green.code == "\u{001B}[32m")
        #expect(TerminalStyle.bold.code == "\u{001B}[1m")
        #expect(TerminalStyle.reset.code == "\u{001B}[0m")
    }

    @Test("Terminal styled returns plain text when color disabled")
    func styledNoColor() {
        let original = Terminal.colorEnabled
        defer { Terminal.setColorEnabled(original) }

        Terminal.setColorEnabled(false)
        let result = Terminal.styled("test", .red)
        #expect(result == "test")
    }

    @Test("Terminal styled applies codes when color enabled")
    func styledWithColor() {
        let original = Terminal.colorEnabled
        defer { Terminal.setColorEnabled(original) }

        Terminal.setColorEnabled(true)
        let result = Terminal.styled("test", .red)
        #expect(result.contains("\u{001B}[31m"))
        #expect(result.contains("\u{001B}[0m"))
        #expect(result.contains("test"))
    }

    @Test("Convenience color methods work")
    func convenienceMethods() {
        let original = Terminal.colorEnabled
        defer { Terminal.setColorEnabled(original) }

        Terminal.setColorEnabled(true)
        #expect(Terminal.red("x").contains("31m"))
        #expect(Terminal.green("x").contains("32m"))
        #expect(Terminal.yellow("x").contains("33m"))
        #expect(Terminal.blue("x").contains("34m"))
        #expect(Terminal.bold("x").contains("1m"))
    }

    @Test("String extension styled works")
    func stringExtension() {
        let original = Terminal.colorEnabled
        defer { Terminal.setColorEnabled(original) }

        Terminal.setColorEnabled(true)
        let result = "hello".styled(.cyan, .bold)
        #expect(result.contains("\u{001B}[36m"))
        #expect(result.contains("\u{001B}[1m"))
    }
}

@Suite("Table Formatter Tests")
struct TableFormatterTests {

    @Test("Basic table rendering")
    func basicTable() {
        var table = TableFormatter(columns: [
            .init(header: "Name"),
            .init(header: "Value"),
        ])
        table.addRow(["foo", "bar"])
        table.addRow(["baz", "qux"])

        let output = table.render()
        #expect(output.contains("Name"))
        #expect(output.contains("Value"))
        #expect(output.contains("foo"))
        #expect(output.contains("bar"))
        #expect(output.contains("---"))
    }

    @Test("Table respects minimum width")
    func minWidth() {
        var table = TableFormatter(columns: [
            .init(header: "A", minWidth: 10),
        ])
        table.addRow(["x"])

        let output = table.render()
        let lines = output.split(separator: "\n")
        #expect(lines[0].count >= 10)
    }

    @Test("Table alignment")
    func alignment() {
        var table = TableFormatter(columns: [
            .init(header: "Left", alignment: .left, minWidth: 10),
            .init(header: "Right", alignment: .right, minWidth: 10),
        ])
        table.addRow(["L", "R"])

        let output = table.render()
        // Left aligned should have text followed by spaces
        // Right aligned should have spaces followed by text
        #expect(output.contains("L         "))
        #expect(output.contains("         R"))
    }

    @Test("Table without header")
    func noHeader() {
        var table = TableFormatter(columns: [
            .init(header: "Col"),
        ])
        table.addRow(["data"])

        let output = table.render(withHeader: false)
        #expect(!output.contains("Col"))
        #expect(output.contains("data"))
        #expect(!output.contains("---"))
    }

    @Test("Empty table")
    func emptyTable() {
        let table = TableFormatter(columns: [
            .init(header: "Name"),
        ])
        let output = table.render()
        #expect(output.contains("Name"))
        #expect(output.contains("---"))
    }
}

@Suite("CSV Formatter Tests")
struct CSVFormatterTests {

    @Test("Basic CSV rendering")
    func basicCSV() {
        var csv = CSVFormatter(headers: ["name", "value"])
        csv.addRow(["foo", "bar"])

        let output = csv.render()
        #expect(output.contains("name,value"))
        #expect(output.contains("foo,bar"))
    }

    @Test("CSV escapes quotes")
    func escapesQuotes() {
        var csv = CSVFormatter(headers: ["text"])
        csv.addRow(["has \"quotes\" inside"])

        let output = csv.render(includeHeader: false)
        #expect(output.contains("\"has \"\"quotes\"\" inside\""))
    }

    @Test("CSV escapes commas")
    func escapesCommas() {
        var csv = CSVFormatter(headers: ["text"])
        csv.addRow(["has, comma"])

        let output = csv.render(includeHeader: false)
        #expect(output.contains("\"has, comma\""))
    }

    @Test("CSV escapes newlines")
    func escapesNewlines() {
        var csv = CSVFormatter(headers: ["text"])
        csv.addRow(["line1\nline2"])

        let output = csv.render(includeHeader: false)
        #expect(output.contains("\"line1\nline2\""))
    }

    @Test("CSV without header")
    func noHeader() {
        var csv = CSVFormatter(headers: ["a", "b"])
        csv.addRow(["1", "2"])

        let output = csv.render(includeHeader: false)
        #expect(!output.contains("a,b"))
        #expect(output == "1,2")
    }
}

@Suite("Output Format Tests")
struct OutputFormatTests {

    @Test("OutputFormat parses valid formats")
    func parseValid() {
        #expect(OutputFormat(from: "table") == .table)
        #expect(OutputFormat(from: "json") == .json)
        #expect(OutputFormat(from: "csv") == .csv)
        #expect(OutputFormat(from: "plain") == .plain)
    }

    @Test("OutputFormat is case insensitive")
    func caseInsensitive() {
        #expect(OutputFormat(from: "TABLE") == .table)
        #expect(OutputFormat(from: "JSON") == .json)
        #expect(OutputFormat(from: "Csv") == .csv)
    }

    @Test("OutputFormat defaults to table for invalid input")
    func defaultsToTable() {
        #expect(OutputFormat(from: "invalid") == .table)
        #expect(OutputFormat(from: "") == .table)
    }

    @Test("OutputFormat allNames contains all formats")
    func allNames() {
        let names = OutputFormat.allNames
        #expect(names.contains("table"))
        #expect(names.contains("json"))
        #expect(names.contains("csv"))
        #expect(names.contains("plain"))
    }
}

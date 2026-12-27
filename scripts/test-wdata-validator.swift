import Foundation

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("❌ \(message)\n", stderr)
        exit(1)
    }
}

func makeRecord(
    code: String,
    name: String,
    ticket: String,
    weight: String = "18220",
    row: Int = 1
) -> WDATARecord {
    WDATARecord(
        sourceFileName: "WDATA.TXT",
        rowNumber: row,
        customerCode: code,
        customerName: name,
        ticketNo: ticket,
        netWeightText: weight,
        dateText: "",
        rawFields: [],
        normalizedTicketNo: WDATAImportValidator.normalizedKey(ticket),
        normalizedCustomerCode: WDATAImportValidator.normalizedKey(code)
    )
}

func state(
    _ record: WDATARecord,
    codes: Set<String> = [],
    names: Set<String> = [],
    pairs: Set<String> = []
) -> WDATAValidationState {
    WDATAImportValidator.validate(
        records: [record],
        knownCustomerCodes: codes,
        knownCustomerNames: names,
        knownCustomerPairs: pairs
    )[0].state
}

// Master data: two customers.
let codes: Set<String> = [
    WDATAImportValidator.normalizedKey("C001"),
    WDATAImportValidator.normalizedKey("C002"),
]
let names: Set<String> = [
    WDATAImportValidator.normalizedKey("อบต. หัวโพ"),
    WDATAImportValidator.normalizedKey("ทต.ประสาทสิทธิ์"),
]
let pairs: Set<String> = [
    WDATAImportValidator.pairKey(code: "C001", name: "อบต. หัวโพ"),
    WDATAImportValidator.pairKey(code: "C002", name: "ทต.ประสาทสิทธิ์"),
]

// A matching pair passes.
expect(
    state(makeRecord(code: "C001", name: "อบต. หัวโพ", ticket: "T-1"), codes: codes, names: names, pairs: pairs) == .pass,
    "matching code/name pair should pass"
)

// Code and name both exist in master but belong to different customers.
expect(
    state(makeRecord(code: "C001", name: "ทต.ประสาทสิทธิ์", ticket: "T-2"), codes: codes, names: names, pairs: pairs)
        == .needsReview("customer code/name conflict"),
    "mismatched code/name pair must be flagged as conflict"
)

// Master keys normalized by normalizedKey: doubled spaces and case in the
// incoming record must still match the master entry.
expect(
    state(makeRecord(code: "c001", name: "อบต.  หัวโพ ", ticket: "T-3"), codes: codes, names: names, pairs: pairs) == .pass,
    "normalizedKey must absorb case and repeated spaces"
)

// Unknown code is reported before pair checking.
expect(
    state(makeRecord(code: "C999", name: "อบต. หัวโพ", ticket: "T-4"), codes: codes, names: names, pairs: pairs)
        == .needsReview("customer code not found in master"),
    "unknown code should be reported as not found"
)

// Duplicate tickets within one batch.
let dup = WDATAImportValidator.validate(records: [
    makeRecord(code: "C001", name: "อบต. หัวโพ", ticket: "T-5", row: 1),
    makeRecord(code: "C001", name: "อบต. หัวโพ", ticket: "t-5 ", row: 2),
])
expect(dup[0].state == .pass, "first ticket should pass")
expect(dup[1].state == .needsReview("duplicate ticket number"), "normalized duplicate ticket must be flagged")

print("✅ WDATA validator checks passed.")

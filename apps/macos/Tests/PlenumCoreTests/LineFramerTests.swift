// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import Testing

@testable import PlenumCore

@Test func framerReturnsOnlyCompleteLines() {
    var framer = LineFramer()
    let first = framer.append(Data("one\ntwo".utf8))
    #expect(first == [Data("one".utf8)])
    #expect(framer.append(Data(" more\n".utf8)) == [Data("two more".utf8)])
}

@Test func framerJoinsMessageSplitAcrossReads() {
    var framer = LineFramer()
    #expect(framer.append(Data("hel".utf8)).isEmpty)
    #expect(framer.append(Data("lo\n".utf8)) == [Data("hello".utf8)])
}

@Test func framerReturnsEveryMessageInOneRead() {
    var framer = LineFramer()
    let lines = framer.append(Data("a\nb\nc\n".utf8))
    #expect(lines == [Data("a".utf8), Data("b".utf8), Data("c".utf8)])
}

@Test func frameEndsTheMessageWithOneNewline() {
    #expect(LineFramer.frame(Data("x".utf8)) == Data("x\n".utf8))
}

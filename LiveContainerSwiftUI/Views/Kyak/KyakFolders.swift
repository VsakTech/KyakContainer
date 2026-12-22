//
//  KyakFolders.swift
//  KyakContainer
//
//  One folder per app, keyed by its bundle folder. A folder exists while an app is in it.
//

import Foundation

enum KyakFolders {
    static func decode(_ data: Data) -> [String: String] {
        (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }

    static var all: [String: String] {
        decode(LCUtils.appGroupUserDefault.data(forKey: KyakKey.folders) ?? Data())
    }

    static func set(_ folder: String?, for app: String) {
        var folders = all
        folders[app] = folder
        LCUtils.appGroupUserDefault.set(try? JSONEncoder().encode(folders), forKey: KyakKey.folders)
    }
}

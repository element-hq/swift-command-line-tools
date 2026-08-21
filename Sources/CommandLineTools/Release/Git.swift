import Foundation

/// A local git repo.
public struct Git {
    /// Clone a repository into a new directory, creating a new `Git` instance.
    public static func clone(repository: URL, directory: URL) throws -> Git {
        if !FileManager.default.fileExists(atPath: directory.path()) {
            try Zsh.run(command: "git clone \(repository.absoluteURL) \(directory.path())")
        }
        return Git(directory: directory)
    }
    
    enum Error: Swift.Error {
        case noOutput
        case notInRepository(URL)
    }
    
    /// The directory of the repo.
    public let directory: URL
    
    public init(directory: URL) {
        self.directory = directory
    }
    
    /// The name of the current branch.
    public var branchName: String {
        get throws {
            guard let output = try Zsh.run(command: "git rev-parse --abbrev-ref HEAD", directory: directory) else { throw Error.noOutput }
            return output.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
    
    /// The hash of the current commit.
    public var commitHash: String {
        get throws {
            guard let output = try Zsh.run(command: "git rev-parse HEAD", directory: directory) else { throw Error.noOutput }
            return output.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
    
    /// The files tracked in the repository, relative to its directory.
    public func listFiles(excluding: [URL] = [], excludingLFS: Bool = false) throws -> [String] {
        var pathspecs = try excluding.map { url -> String in
            guard directory.contains(url) else { throw Error.notInRepository(url) }
            let relativePath = url.pathComponents.dropFirst(directory.pathComponents.count).joined(separator: "/")
            return "':(exclude)\(relativePath)'"
        }
        if excludingLFS {
            pathspecs.append("':(exclude,attr:filter=lfs)'")
        }
        let pathspec = pathspecs.isEmpty ? "" : " " + pathspecs.joined(separator: " ")
        let output = try Zsh.run(command: "git ls-files\(pathspec)", directory: directory) ?? ""
        return output.split(separator: "\n").map(String.init)
    }
    
    /// Download objects and refs from another repository
    public func fetch() throws {
        try Zsh.run(command: "git fetch", directory: directory)
    }
    
    /// Switch branches or restore working tree files
    public func checkout(branch: String) throws {
        try Zsh.run(command: "git checkout \(branch)", directory: directory)
    }
    
    /// Add file contents to the index.
    public func add(files: String...) throws {
        try Zsh.run(command: "git add \(files.joined(separator: " "))", directory: directory)
    }
    
    /// Record changes to the repository.
    public func commit(message: String) throws {
        try Zsh.run(command: "git commit -m \"\(message)\"", directory: directory)
    }
    
    /// Update remote refs along with associated objects.
    public func push() throws {
        try Zsh.run(command: "git push", directory: directory)
    }
    
    /// Reset any changes in the repository.
    public func reset(hard: Bool = false) throws {
        try Zsh.run(command: "git reset\(hard ? " --hard" : "")", directory: directory)
    }
    
    /// Clean any untracked files (and optionally directories) in the repository.
    public func clean(includeDirectories: Bool = false) throws {
        try Zsh.run(command: "git clean -f\(includeDirectories ? "" : "d")", directory: directory)
    }
}

private extension URL {
    /// Whether this file URL contains the given file URL.
    func contains(_ url: URL) -> Bool {
        url.pathComponents.starts(with: pathComponents)
    }
}

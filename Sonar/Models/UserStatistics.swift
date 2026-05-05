import Foundation
import SwiftData

@Model
class UserStatistics {
    var user: User
    var correctGuesses: Int
    var incorrectGuesses: Int
    var fastestAlbum: String?
    var fastestAlbumTime: Double
    var fastestPlaylist: String?
    var fastestPlaylistTime: Double
    var multiplayerWins: Int
    var singleplayerWins: Int
    var perfectWins: Int
    var currentStreak: Int
    var bestStreak: Int
    var averageTimes: [Double]

    init(user: User, correctGuesses: Int, incorrectGuesses: Int, fastestAlbum: String?, fastestAlbumTime: Double, fastestPlaylist: String?, fastestPlaylistTime: Double, multiplayerWins: Int, singleplayerWins: Int, perfectWins: Int, currentStreak: Int, bestStreak: Int, averageTimes: [Double]) {
        self.user = user
        self.correctGuesses = correctGuesses
        self.incorrectGuesses = incorrectGuesses
        self.fastestAlbum = fastestAlbum
        self.fastestAlbumTime = fastestAlbumTime
        self.fastestPlaylist = fastestPlaylist
        self.fastestPlaylistTime = fastestPlaylistTime
        self.multiplayerWins = multiplayerWins
        self.singleplayerWins = singleplayerWins
        self.perfectWins = perfectWins
        self.currentStreak = currentStreak
        self.bestStreak = bestStreak
        self.averageTimes = averageTimes
    }
}

func getNewStats(_ user: User) -> UserStatistics{
    return UserStatistics(
        user: user,
        correctGuesses: 0,
        incorrectGuesses: 0,
        fastestAlbum: nil,
        fastestAlbumTime: .infinity,
        fastestPlaylist: nil,
        fastestPlaylistTime: .infinity,
        multiplayerWins: 0,
        singleplayerWins: 0,
        perfectWins: 0,
        currentStreak: 0,
        bestStreak: 0,
        averageTimes: []
    )
}

func getUserStats(for user: User, in context: ModelContext) -> UserStatistics {
    let descriptor = FetchDescriptor<UserStatistics>(
        predicate: #Predicate<UserStatistics> { $0.user.id == user.id }
    )
    
    do {
        if let existing = try context.fetch(descriptor).first {
            return existing
        }
        
        let stats = getNewStats(user)
        context.insert(stats)
        return stats
    } catch {
        let stats = getNewStats(user)
        context.insert(stats)
        return stats
    }
}

func recordGame(for user: User, in context: ModelContext, correctGuesses: Int, incorrectGuesses: Int, score: Int, mediaSource: any MediaItem, times: [Double], perfect: Bool) async {
    let stats = getUserStats(for: user, in: context)
    stats.correctGuesses += correctGuesses
    stats.incorrectGuesses += incorrectGuesses
    stats.perfectWins += perfect ? 1 : 0
    
    let averageTime = arrayAverage(times)
    stats.averageTimes.append(averageTime)
    
    if isWin(score: score, numTracks: correctGuesses + incorrectGuesses) {
        stats.singleplayerWins += 1
        stats.currentStreak += 1
        if stats.currentStreak > stats.bestStreak {
            stats.bestStreak = stats.currentStreak
        }
    } else {
        stats.currentStreak = 0
    }
    
    if mediaSource.isPlaylist && stats.fastestPlaylistTime > averageTime {
        stats.fastestPlaylistTime = averageTime
        stats.fastestPlaylist = mediaSource.id
    } else if !mediaSource.isPlaylist && stats.fastestAlbumTime > averageTime {
        stats.fastestAlbumTime = averageTime
        stats.fastestAlbum = mediaSource.id
    }

    context.insert(RecentGame(mediaId: mediaSource.id, isPlaylist: mediaSource.isPlaylist))
}

@Model
class RecentGame {
    var mediaId: String
    var isPlaylist: Bool
    var playedAt: Date

    init(mediaId: String, isPlaylist: Bool) {
        self.mediaId = mediaId
        self.isPlaylist = isPlaylist
        self.playedAt = Date()
    }
}

func isWin(score: Int, numTracks: Int) -> Bool {
    return Double(score) / Double(numTracks) > 0.66
}

func arrayAverage(_ array: [Double]) -> Double {
    array.isEmpty ? 0 : (array.reduce(0, +) / Double(array.count))
}

import Foundation

// MARK: - Profile Model
struct Profile: Codable {
    let id: String
    let email: String
    var fullName: String
    var career: String?
    var semester: Int?
    var bio: String?
    var isTutor: Bool
    var profileImageUrl: String?
    let createdAt: String
    let updatedAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case email
        case fullName = "full_name"
        case career
        case semester
        case bio
        case isTutor = "is_tutor"
        case profileImageUrl = "profile_image_url"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

// MARK: - Tutor Subject Model
struct TutorSubject: Codable, Identifiable {
    let id: String
    let tutorId: String
    var subjectName: String
    var topics: [String]
    var availableDays: [String]
    var availableHours: String
    var modality: String // "presencial", "remoto", "ambos"
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case tutorId = "tutor_id"
        case subjectName = "subject_name"
        case topics
        case availableDays = "available_days"
        case availableHours = "available_hours"
        case modality
        case createdAt = "created_at"
    }
}

// MARK: - Session Model (para futuras fases)
struct Session: Codable, Identifiable {
    let id: String
    let tutorId: String
    let studentId: String
    var subjectName: String
    var topic: String?
    var sessionDate: String
    var sessionTime: String
    var duration: Int
    var location: String
    var modality: String
    var status: String // "pendiente", "confirmada", "completada", "cancelada"
    let createdAt: String
    let updatedAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case tutorId = "tutor_id"
        case studentId = "student_id"
        case subjectName = "subject_name"
        case topic
        case sessionDate = "session_date"
        case sessionTime = "session_time"
        case duration
        case location
        case modality
        case status
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

// MARK: - Review Model (para futuras fases)
struct Review: Codable, Identifiable {
    let id: String
    let sessionId: String
    let reviewerId: String
    let reviewedId: String
    var rating: Int
    var comment: String?
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case sessionId = "session_id"
        case reviewerId = "reviewer_id"
        case reviewedId = "reviewed_id"
        case rating
        case comment
        case createdAt = "created_at"
    }
}

// MARK: - Tutor Profile (Profile + Subjects)
struct TutorProfile {
    let profile: Profile
    let subjects: [TutorSubject]
    
    // Materia principal (la primera)
    var mainSubject: TutorSubject? {
        return subjects.first
    }
    
    // Rating promedio (para futuras fases)
    var averageRating: Double = 0.0
    var totalReviews: Int = 0
}

// MARK: - Search Filters
struct SearchFilters {
    var searchText: String = ""
    var modality: String? = nil // "presencial", "remoto", o nil para todos
    var selectedDays: Set<String> = []
    
    var isActive: Bool {
        return !searchText.isEmpty || modality != nil || !selectedDays.isEmpty
    }
}

// MARK: - Favorite Model
struct Favorite: Codable, Identifiable {
    let id: String
    let studentId: String
    let tutorId: String
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case studentId = "student_id"
        case tutorId = "tutor_id"
        case createdAt = "created_at"
    }
}

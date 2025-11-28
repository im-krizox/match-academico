import Foundation
import Supabase

class SupabaseManager {
    static let shared = SupabaseManager()
    
    let client: SupabaseClient
    
    private init() {
        // REEMPLAZA estas credenciales con las tuyas de Supabase
        let supabaseURL = URL(string: "https://szcgtognlbrzzojkldow.supabase.co")!
        let supabaseKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InN6Y2d0b2dubGJyenpvamtsZG93Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjM1MTg0MDQsImV4cCI6MjA3OTA5NDQwNH0.iQz9SBICX_1LwdSlMizRMgP6-jq9XNXe1xmDclxrfQA"
        
        client = SupabaseClient(
            supabaseURL: supabaseURL,
            supabaseKey: supabaseKey
        )
    }
}

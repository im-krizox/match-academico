import UIKit
import Supabase

// MARK: - DTO para actualizar el perfil en Supabase
struct ProfileUpdate: Encodable {
    let is_tutor: Bool
    let bio: String?
    let updated_at: String

    enum CodingKeys: String, CodingKey {
        case is_tutor
        case bio
        case updated_at
    }
    
    // Importante: si bio es nil, la mandamos como null para que Supabase la ponga en NULL
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(is_tutor, forKey: .is_tutor)
        
        if let bio = bio {
            try container.encode(bio, forKey: .bio)
        } else {
            try container.encodeNil(forKey: .bio)
        }
        
        try container.encode(updated_at, forKey: .updated_at)
    }
}

class ProfileViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var profileImageView: UIImageView!
    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var emailLabel: UILabel!
    @IBOutlet weak var careerLabel: UILabel!
    @IBOutlet weak var semesterLabel: UILabel!
    @IBOutlet weak var isTutorSwitch: UISwitch!
    @IBOutlet weak var bioTextView: UITextView!
    @IBOutlet weak var saveButton: UIButton!
    @IBOutlet weak var logoutButton: UIButton!
    @IBOutlet weak var manageSubjectsButton: UIButton!
    
    // MARK: - Properties
    private var currentProfile: Profile?
    private var userId: String?
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        // Observar cambios en el switch
        isTutorSwitch.addTarget(self, action: #selector(tutorSwitchChanged), for: .valueChanged)
        loadUserProfile()
    }
    
    @objc private func tutorSwitchChanged() {
        updateManageSubjectsButton()
    }
    
    // MARK: - Setup
    private func setupUI() {
        title = "Mi Perfil"
        
        // Hacer la imagen circular
        profileImageView.layer.cornerRadius = profileImageView.frame.width / 2
        profileImageView.clipsToBounds = true
        profileImageView.layer.borderWidth = 3
        profileImageView.layer.borderColor = UIColor.systemBlue.cgColor
        
        // Configurar TextView
        bioTextView.layer.cornerRadius = 8
        bioTextView.layer.borderWidth = 1
        bioTextView.layer.borderColor = UIColor.systemGray4.cgColor
        bioTextView.delegate = self
        
        // Placeholder para bioTextView (se muestra cuando está vacío)
        if bioTextView.text.isEmpty {
            bioTextView.text = "Cuéntanos sobre ti..."
            bioTextView.textColor = .systemGray3
        }
        
        // Redondear botón
        saveButton.layer.cornerRadius = 10
        saveButton.clipsToBounds = true
        
        // Botón de editar en navigation bar
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Editar",
            style: .plain,
            target: self,
            action: #selector(editProfileTapped)
        )
        
        // Gesto para cerrar teclado
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        view.addGestureRecognizer(tapGesture)
        
        // Configurar botón de materias
        manageSubjectsButton.layer.cornerRadius = 10
        manageSubjectsButton.clipsToBounds = true
        manageSubjectsButton.isHidden = true // Oculto por defecto
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    @objc private func editProfileTapped() {
        // Navegar a pantalla de edición
        performSegue(withIdentifier: "showEditProfile", sender: nil)
    }
    
    // MARK: - Navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showEditProfile",
           let editVC = segue.destination as? EditProfileViewController {
            editVC.currentProfile = currentProfile
        }
    }
    
    // MARK: - Load Data
    private func loadUserProfile() {
        let activityIndicator = showLoadingIndicator()
        
        Task {
            do {
                // Obtener el usuario actual
                let user = try await SupabaseManager.shared.client.auth.session.user
                userId = user.id.uuidString
                
                // Consultar el perfil desde la tabla profiles
                let profile: Profile = try await SupabaseManager.shared.client
                    .from("profiles")
                    .select()
                    .eq("id", value: user.id.uuidString)
                    .single()
                    .execute()
                    .value
                
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    self.currentProfile = profile
                    self.updateUI(with: profile)
                }
                
            } catch {
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    showAlert(message: "Error al cargar perfil: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func updateUI(with profile: Profile) {
        nameLabel.text = profile.fullName
        emailLabel.text = profile.email
        careerLabel.text = profile.career ?? "Sin carrera"
        semesterLabel.text = "Semestre: \(profile.semester ?? 0)"
        isTutorSwitch.isOn = profile.isTutor
        
        if let bio = profile.bio, !bio.isEmpty {
            bioTextView.text = bio
            bioTextView.textColor = .label
        } else {
            bioTextView.text = "Cuéntanos sobre ti..."
            bioTextView.textColor = .systemGray3
        }
        
        // Si tiene URL de imagen, cargarla (por ahora dejamos el placeholder)
        if let imageUrl = profile.profileImageUrl {
            // TODO: Cargar imagen desde URL en futuras fases
            print("Image URL: \(imageUrl)")
        }
        
        updateManageSubjectsButton()
    }
    
    private func updateManageSubjectsButton() {
        // Mostrar botón solo si es tutor
        manageSubjectsButton.isHidden = !isTutorSwitch.isOn
    }
    
    // MARK: - Actions
    @IBAction func saveButtonTapped(_ sender: UIButton) {
        guard let userId = userId else { return }
        
        // Validar que el TextView no tenga el placeholder
        let bioText = bioTextView.textColor == .systemGray3 ? nil : bioTextView.text
        
        updateProfile(
            userId: userId,
            isTutor: isTutorSwitch.isOn,
            bio: bioText
        )
    }
    
    @IBAction func logoutButtonTapped(_ sender: UIButton) {
        let alert = UIAlertController(
            title: "Cerrar Sesión",
            message: "¿Estás seguro que deseas cerrar sesión?",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alert.addAction(UIAlertAction(title: "Cerrar Sesión", style: .destructive) { [weak self] _ in
            self?.performLogout()
        })
        
        present(alert, animated: true)
    }
    
    @IBAction func manageSubjectsButtonTapped(_ sender: UIButton) {
        performSegue(withIdentifier: "showTutorSubjects", sender: nil)
    }
    
    // MARK: - Update Profile
    private func updateProfile(userId: String, isTutor: Bool, bio: String?) {
        let activityIndicator = showLoadingIndicator()

        Task {
            do {
                // Crear el cuerpo de la actualización
                let formatter = ISO8601DateFormatter()
                let body = ProfileUpdate(
                    is_tutor: isTutor,
                    bio: bio, // si es nil se mandará como null gracias al encode personalizado
                    updated_at: formatter.string(from: Date())
                )

                // Actualizar perfil en Supabase
                try await SupabaseManager.shared.client
                    .from("profiles")
                    .update(body)
                    .eq("id", value: userId)
                    .execute()

                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    showAlert(message: "Perfil actualizado correctamente")
                    // Recargar perfil
                    loadUserProfile()
                }

            } catch {
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    showAlert(message: "Error al actualizar: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - Logout
    private func performLogout() {
        Task {
            do {
                try await SupabaseManager.shared.client.auth.signOut()
                
                await MainActor.run {
                    // Volver a la pantalla de login
                    navigateToLogin()
                }
                
            } catch {
                await MainActor.run {
                    showAlert(message: "Error al cerrar sesión: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func navigateToLogin() {
        // Obtener el window scene
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else { return }
        
        // Crear el login view controller desde el storyboard
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let loginNav = storyboard.instantiateInitialViewController() {
            window.rootViewController = loginNav
            
            // Animación de transición
            UIView.transition(with: window,
                            duration: 0.3,
                            options: .transitionCrossDissolve,
                            animations: nil)
        }
    }
    
    // MARK: - Helpers
    private func showLoadingIndicator() -> UIActivityIndicatorView {
        let activityIndicator = UIActivityIndicatorView(style: .large)
        activityIndicator.center = view.center
        activityIndicator.startAnimating()
        view.addSubview(activityIndicator)
        return activityIndicator
    }
    
    private func showAlert(message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UITextViewDelegate
extension ProfileViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.textColor == .systemGray3 {
            textView.text = ""
            textView.textColor = .label
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.isEmpty {
            textView.text = "Cuéntanos sobre ti..."
            textView.textColor = .systemGray3
        }
    }
}


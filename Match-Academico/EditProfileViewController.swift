import UIKit
import Supabase

// MARK: - Payload para actualizar el perfil
struct ProfileUpdatePayload: Encodable {
    let full_name: String
    let updated_at: String
    let career: String?
    let semester: Int?
}

class EditProfileViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var nameTextField: UITextField!
    @IBOutlet weak var careerTextField: UITextField!
    @IBOutlet weak var semesterTextField: UITextField!
    @IBOutlet weak var saveButton: UIButton!
    
    // MARK: - Properties
    var currentProfile: Profile?
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadCurrentData()
    }
    
    // MARK: - Setup
    private func setupUI() {
        title = "Editar Perfil"
        
        // Redondear botón
        saveButton.layer.cornerRadius = 10
        saveButton.clipsToBounds = true
        
        // Botón de cancelar
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            title: "Cancelar",
            style: .plain,
            target: self,
            action: #selector(cancelTapped)
        )
        
        // Gesto para cerrar teclado
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    @objc private func cancelTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    private func loadCurrentData() {
        guard let profile = currentProfile else { return }
        
        nameTextField.text = profile.fullName
        careerTextField.text = profile.career
        if let semester = profile.semester, semester > 0 {
            semesterTextField.text = "\(semester)"
        }
    }
    
    // MARK: - Actions
    @IBAction func saveButtonTapped(_ sender: UIButton) {
        guard let name = nameTextField.text, !name.isEmpty else {
            showAlert(message: "Por favor ingresa tu nombre")
            return
        }
        
        let career = careerTextField.text?.isEmpty == false ? careerTextField.text : nil
        var semester: Int? = nil
        
        if let semesterText = semesterTextField.text, !semesterText.isEmpty {
            semester = Int(semesterText)
            if semester == nil || semester! < 1 || semester! > 10 {
                showAlert(message: "El semestre debe ser un número entre 1 y 10")
                return
            }
        }
        
        updateProfile(name: name, career: career, semester: semester)
    }
    
    // MARK: - Update Profile
    private func updateProfile(name: String, career: String?, semester: Int?) {
        guard let userId = currentProfile?.id else { return }
        
        let activityIndicator = showLoadingIndicator()
        
        let payload = ProfileUpdatePayload(
            full_name: name,
            updated_at: ISO8601DateFormatter().string(from: Date()),
            career: career,
            semester: semester
        )
        
        Task {
            do {
                try await SupabaseManager.shared.client
                    .from("profiles")
                    .update(payload)
                    .eq("id", value: userId)
                    .execute()
                
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    showSuccessAlert()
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
    
    private func showSuccessAlert() {
        let alert = UIAlertController(
            title: "¡Perfil actualizado!",
            message: "Tus cambios se han guardado correctamente",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        })
        present(alert, animated: true)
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

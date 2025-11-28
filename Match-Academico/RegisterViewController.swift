import UIKit

import Supabase

class RegisterViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var fullNameTextField: UITextField!
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!
    @IBOutlet weak var confirmPasswordTextField: UITextField!
    @IBOutlet weak var registerButton: UIButton!
    @IBOutlet weak var cancelButton: UIButton!
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    // MARK: - Setup
    private func setupUI() {
        title = "Crear Cuenta"
        
        // Redondear botón
        registerButton.layer.cornerRadius = 10
        registerButton.clipsToBounds = true
        
        // Gesto para cerrar teclado
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    // MARK: - Actions
    @IBAction func registerButtonTapped(_ sender: UIButton) {
        guard let fullName = fullNameTextField.text, !fullName.isEmpty,
              let email = emailTextField.text, !email.isEmpty,
              let password = passwordTextField.text, !password.isEmpty,
              let confirmPassword = confirmPasswordTextField.text, !confirmPassword.isEmpty else {
            showAlert(message: "Por favor completa todos los campos")
            return
        }
        
        // Validaciones
        guard password.count >= 6 else {
            showAlert(message: "La contraseña debe tener al menos 6 caracteres")
            return
        }
        
        guard password == confirmPassword else {
            showAlert(message: "Las contraseñas no coinciden")
            return
        }
        
        guard isValidEmail(email) else {
            showAlert(message: "Por favor ingresa un correo válido")
            return
        }
        
        registerUser(fullName: fullName, email: email, password: password)
    }
    
    @IBAction func cancelButtonTapped(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }
    
    // MARK: - Authentication
    private func registerUser(fullName: String, email: String, password: String) {
        let activityIndicator = showLoadingIndicator()
        
        Task {
            do {
                // Crear usuario en Supabase Auth
                let response = try await SupabaseManager.shared.client.auth.signUp(
                    email: email,
                    password: password,
                    data: ["full_name": .string(fullName)]
                )
                
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                }
                
                if response.user != nil {
                    await MainActor.run {
                        showSuccessAlert()
                    }
                }
                
            } catch {
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    showAlert(message: "Error al registrar: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func showSuccessAlert() {
        let alert = UIAlertController(
            title: "¡Registro exitoso!",
            message: "Tu cuenta ha sido creada. Ya puedes iniciar sesión.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        })
        present(alert, animated: true)
    }
    
    // MARK: - Helpers
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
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

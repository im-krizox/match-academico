import UIKit
import Supabase   // <- necesario para client, auth, etc.

class LoginViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!
    @IBOutlet weak var loginButton: UIButton!
    @IBOutlet weak var registerButton: UIButton!
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    // MARK: - Setup
    private func setupUI() {
        // Redondear botón de login
        loginButton.layer.cornerRadius = 10
        loginButton.clipsToBounds = true
        
        // Configurar teclado
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    // MARK: - Actions
    @IBAction func loginButtonTapped(_ sender: UIButton) {
        guard let email = emailTextField.text, !email.isEmpty,
              let password = passwordTextField.text, !password.isEmpty else {
            showAlert(message: "Por favor completa todos los campos")
            return
        }
        
        loginUser(email: email, password: password)
    }
    
    @IBAction func registerButtonTapped(_ sender: UIButton) {
        // Navegar a pantalla de registro
        performSegue(withIdentifier: "showRegister", sender: nil)
    }
    
    // MARK: - Authentication
    private func loginUser(email: String, password: String) {
        let activityIndicator = showLoadingIndicator()
        
        Task {
            do {
                let response = try await SupabaseManager.shared.client.auth.signIn(
                    email: email,
                    password: password
                )
                
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    
                    // response.user es un User no opcional
                    let user = response.user
                    print("Usuario logueado: \(user.email ?? "sin email")")
                    
                    navigateToHome()
                }
                
            } catch {
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    showAlert(message: "Error al iniciar sesión: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func navigateToHome() {
        // Obtener el window scene
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else { return }
        
        // Crear el tab bar controller desde el storyboard
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        
        // Instanciar el Tab Bar Controller
        // NOTA: Debes darle un Storyboard ID al Tab Bar Controller
        if let tabBarController = storyboard.instantiateViewController(withIdentifier: "MainTabBar") as? UITabBarController {
            window.rootViewController = tabBarController
            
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

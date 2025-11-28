import UIKit
import Supabase
import Auth

class RequestSessionViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var tutorNameLabel: UILabel!
    @IBOutlet weak var subjectPicker: UIPickerView!
    @IBOutlet weak var datePicker: UIDatePicker!
    @IBOutlet weak var modalitySegmentedControl: UISegmentedControl!
    @IBOutlet weak var notesTextView: UITextView!
    @IBOutlet weak var sendRequestButton: UIButton!
    
    // MARK: - Properties
    var tutor: TutorProfile!
    private var currentUserId: String?
    private var selectedSubject: TutorSubject?
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadCurrentUser()
    }
    
    // MARK: - Setup
    private func setupUI() {
        title = "Solicitar Sesión"
        
        // Configurar tutor name
        tutorNameLabel.text = "Tutor: \(tutor.profile.fullName)"
        tutorNameLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        
        // Configurar picker
        subjectPicker.delegate = self
        subjectPicker.dataSource = self
        
        // Seleccionar primera materia por defecto
        if !tutor.subjects.isEmpty {
            selectedSubject = tutor.subjects[0]
        }
        
        // Configurar date picker
        datePicker.minimumDate = Date()
        datePicker.preferredDatePickerStyle = .compact
        datePicker.locale = Locale(identifier: "es_MX")
        
        // Configurar segmented control
        modalitySegmentedControl.removeAllSegments()
        modalitySegmentedControl.insertSegment(withTitle: "Presencial", at: 0, animated: false)
        modalitySegmentedControl.insertSegment(withTitle: "Virtual", at: 1, animated: false)
        modalitySegmentedControl.selectedSegmentIndex = 0
        
        // Configurar notes text view
        notesTextView.layer.cornerRadius = 8
        notesTextView.layer.borderWidth = 1
        notesTextView.layer.borderColor = UIColor.systemGray4.cgColor
        notesTextView.font = .systemFont(ofSize: 16)
        notesTextView.text = "Notas adicionales (opcional)..."
        notesTextView.textColor = .systemGray
        notesTextView.delegate = self
        
        // Configurar botón
        sendRequestButton.layer.cornerRadius = 10
        sendRequestButton.clipsToBounds = true
        sendRequestButton.backgroundColor = .systemBlue
        sendRequestButton.setTitle("Enviar Solicitud", for: .normal)
        sendRequestButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
    }
    
    private func loadCurrentUser() {
        Task {
            do {
                let user = try await SupabaseManager.shared.client.auth.session.user
                currentUserId = user.id.uuidString
            } catch {
                print("Error loading user: \(error)")
                await MainActor.run {
                    showAlert(title: "Error", message: "No se pudo cargar la información del usuario")
                }
            }
        }
    }
    
    // MARK: - Actions
    @IBAction func sendRequestButtonTapped(_ sender: UIButton) {
        sendSessionRequest()
    }
    
    @IBAction func cancelButtonTapped(_ sender: UIBarButtonItem) {
        dismiss(animated: true)
    }
    
    // MARK: - Request Logic
    private func sendSessionRequest() {
        guard let userId = currentUserId else {
            showAlert(title: "Error", message: "Usuario no identificado")
            return
        }
        
        guard let subject = selectedSubject else {
            showAlert(title: "Error", message: "Por favor selecciona una materia")
            return
        }
        
        // Validar que la fecha sea futura
        guard datePicker.date > Date() else {
            showAlert(title: "Error", message: "Por favor selecciona una fecha futura")
            return
        }
        
        let activityIndicator = showLoadingIndicator()
        sendRequestButton.isEnabled = false
        
        Task {
            do {
                let modality = modalitySegmentedControl.selectedSegmentIndex == 0 ? "presencial" : "virtual"
                
                let notes = notesTextView.textColor == .systemGray ? "" : notesTextView.text ?? ""
                
                struct SessionRequestInsert: Codable {
                    let student_id: String
                    let tutor_id: String
                    let subject_id: String
                    let requested_date: String
                    let modality: String
                    let notes: String
                    let status: String
                }
                
                let sessionRequest = SessionRequestInsert(
                    student_id: userId,
                    tutor_id: tutor.profile.id,
                    subject_id: subject.id,
                    requested_date: ISO8601DateFormatter().string(from: datePicker.date),
                    modality: modality,
                    notes: notes,
                    status: "pending"
                )
                
                try await SupabaseManager.shared.client
                    .from("session_requests")
                    .insert(sessionRequest)
                    .execute()
                
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    sendRequestButton.isEnabled = true
                    
                    showSuccessAlert()
                }
            } catch {
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    sendRequestButton.isEnabled = true
                    showAlert(title: "Error", message: "No se pudo enviar la solicitud: \(error.localizedDescription)")
                }
            }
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
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func showSuccessAlert() {
        let alert = UIAlertController(
            title: "¡Solicitud Enviada!",
            message: "Tu solicitud de sesión ha sido enviada al tutor. Te notificaremos cuando responda.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.dismiss(animated: true)
        })
        present(alert, animated: true)
    }
}

// MARK: - UIPickerViewDelegate & DataSource
extension RequestSessionViewController: UIPickerViewDelegate, UIPickerViewDataSource {
    func numberOfComponents(in pickerView: UIPickerView) -> Int {
        return 1
    }
    
    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        return tutor.subjects.count
    }
    
    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        return tutor.subjects[row].subjectName
    }
    
    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        selectedSubject = tutor.subjects[row]
    }
}

// MARK: - UITextViewDelegate
extension RequestSessionViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.textColor == .systemGray {
            textView.text = ""
            textView.textColor = .label
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.isEmpty {
            textView.text = "Notas adicionales (opcional)..."
            textView.textColor = .systemGray
        }
    }
}

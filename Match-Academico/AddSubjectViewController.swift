import UIKit
import Supabase

// MARK: - Data Models
struct TutorSubjectInsert: Encodable {
    let tutor_id: String
    let subject_name: String
    let topics: [String]
    let available_days: [String]
    let available_hours: String
    let modality: String
}

struct TutorSubjectUpdate: Encodable {
    let subject_name: String
    let topics: [String]
    let available_days: [String]
    let available_hours: String
    let modality: String
}

class AddSubjectViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var subjectNameTextField: UITextField!
    @IBOutlet weak var topicsTextView: UITextView!
    @IBOutlet weak var mondayButton: UIButton!
    @IBOutlet weak var tuesdayButton: UIButton!
    @IBOutlet weak var wednesdayButton: UIButton!
    @IBOutlet weak var thursdayButton: UIButton!
    @IBOutlet weak var fridayButton: UIButton!
    @IBOutlet weak var saturdayButton: UIButton!
    @IBOutlet weak var sundayButton: UIButton!
    @IBOutlet weak var hoursTextField: UITextField!
    @IBOutlet weak var modalitySegmentedControl: UISegmentedControl!
    @IBOutlet weak var saveButton: UIButton!
    
    // MARK: - Properties
    var userId: String?
    var subjectToEdit: TutorSubject?
    
    private var dayButtons: [UIButton] = []
    private var selectedDays: Set<String> = []
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadDataIfEditing()
    }
    
    // MARK: - Setup
    private func setupUI() {
        title = subjectToEdit == nil ? "Agregar Materia" : "Editar Materia"
        
        // Configurar botones de días
        dayButtons = [mondayButton, tuesdayButton, wednesdayButton, thursdayButton,
                      fridayButton, saturdayButton, sundayButton]
        
        for button in dayButtons {
            button.layer.cornerRadius = 8
            button.layer.borderWidth = 1.5
            button.layer.borderColor = UIColor.systemBlue.cgColor
            button.backgroundColor = .clear
            button.setTitleColor(.systemBlue, for: .normal)
            button.setTitleColor(.white, for: .selected)
            button.addTarget(self, action: #selector(dayButtonTapped(_:)), for: .touchUpInside)
        }
        
        // Configurar TextView
        topicsTextView.layer.cornerRadius = 8
        topicsTextView.layer.borderWidth = 1
        topicsTextView.layer.borderColor = UIColor.systemGray4.cgColor
        topicsTextView.delegate = self
        
        if topicsTextView.text.isEmpty {
            topicsTextView.text = "Ej. Límites, Derivadas, Integrales"
            topicsTextView.textColor = .systemGray3
        }
        
        // Redondear botón
        saveButton.layer.cornerRadius = 10
        saveButton.clipsToBounds = true
        
        // Configurar Segmented Control
        modalitySegmentedControl.selectedSegmentIndex = 0
        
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
        
        // Observar teclado para ajustar scroll view
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    @objc private func cancelTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func keyboardWillShow(notification: NSNotification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let contentInsets = UIEdgeInsets(top: 0, left: 0, bottom: keyboardFrame.height, right: 0)
        scrollView.contentInset = contentInsets
        scrollView.scrollIndicatorInsets = contentInsets
    }
    
    @objc private func keyboardWillHide(notification: NSNotification) {
        scrollView.contentInset = .zero
        scrollView.scrollIndicatorInsets = .zero
    }
    
    private func loadDataIfEditing() {
        guard let subject = subjectToEdit else { return }
        
        subjectNameTextField.text = subject.subjectName
        topicsTextView.text = subject.topics.joined(separator: ", ")
        topicsTextView.textColor = .label
        hoursTextField.text = subject.availableHours
        
        // Seleccionar días
        for day in subject.availableDays {
            selectedDays.insert(day)
        }
        updateDayButtons()
        
        // Seleccionar modalidad
        switch subject.modality {
        case "presencial":
            modalitySegmentedControl.selectedSegmentIndex = 0
        case "remoto":
            modalitySegmentedControl.selectedSegmentIndex = 1
        case "ambos":
            modalitySegmentedControl.selectedSegmentIndex = 2
        default:
            modalitySegmentedControl.selectedSegmentIndex = 0
        }
    }
    
    @objc private func dayButtonTapped(_ sender: UIButton) {
        let days = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"]
        guard let index = dayButtons.firstIndex(of: sender) else { return }
        let day = days[index]
        
        if selectedDays.contains(day) {
            selectedDays.remove(day)
        } else {
            selectedDays.insert(day)
        }
        
        updateDayButtons()
    }
    
    private func updateDayButtons() {
        let days = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"]
        
        for (index, button) in dayButtons.enumerated() {
            let day = days[index]
            let isSelected = selectedDays.contains(day)
            
            button.isSelected = isSelected
            button.backgroundColor = isSelected ? .systemBlue : .clear
            button.setTitleColor(isSelected ? .white : .systemBlue, for: .normal)
        }
    }
    
    // MARK: - Actions
    @IBAction func saveButtonTapped(_ sender: UIButton) {
        guard let subjectName = subjectNameTextField.text, !subjectName.isEmpty else {
            showAlert(message: "Ingresa el nombre de la materia")
            return
        }
        
        guard topicsTextView.textColor != .systemGray3, !topicsTextView.text.isEmpty else {
            showAlert(message: "Ingresa los temas que dominas")
            return
        }
        
        guard !selectedDays.isEmpty else {
            showAlert(message: "Selecciona al menos un día disponible")
            return
        }
        
        guard let hours = hoursTextField.text, !hours.isEmpty else {
            showAlert(message: "Ingresa tu horario disponible")
            return
        }
        
        // Procesar temas (separados por coma)
        let topics = topicsTextView.text
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        
        guard !topics.isEmpty else {
            showAlert(message: "Ingresa al menos un tema")
            return
        }
        
        // Obtener modalidad
        let modalities = ["presencial", "remoto", "ambos"]
        let modality = modalities[modalitySegmentedControl.selectedSegmentIndex]
        
        // Guardar o actualizar
        if let subject = subjectToEdit {
            updateSubject(
                id: subject.id,
                name: subjectName,
                topics: topics,
                days: Array(selectedDays),
                hours: hours,
                modality: modality
            )
        } else {
            createSubject(
                name: subjectName,
                topics: topics,
                days: Array(selectedDays),
                hours: hours,
                modality: modality
            )
        }
    }
    
    // MARK: - Database Operations
    private func createSubject(name: String, topics: [String], days: [String], hours: String, modality: String) {
        guard let userId = userId else { return }
        
        let activityIndicator = showLoadingIndicator()
        
        Task {
            do {
                let subjectData = TutorSubjectInsert(
                    tutor_id: userId,
                    subject_name: name,
                    topics: topics,
                    available_days: days,
                    available_hours: hours,
                    modality: modality
                )
                
                try await SupabaseManager.shared.client
                    .from("tutor_subjects")
                    .insert(subjectData)
                    .execute()
                
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    showSuccessAlert(message: "Materia agregada correctamente")
                }
                
            } catch {
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    showAlert(message: "Error al guardar: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func updateSubject(id: String, name: String, topics: [String], days: [String], hours: String, modality: String) {
        let activityIndicator = showLoadingIndicator()
        
        Task {
            do {
                let subjectData = TutorSubjectUpdate(
                    subject_name: name,
                    topics: topics,
                    available_days: days,
                    available_hours: hours,
                    modality: modality
                )
                
                try await SupabaseManager.shared.client
                    .from("tutor_subjects")
                    .update(subjectData)
                    .eq("id", value: id)
                    .execute()
                
                await MainActor.run {
                    activityIndicator.stopAnimating()
                    activityIndicator.removeFromSuperview()
                    showSuccessAlert(message: "Materia actualizada correctamente")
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
    
    private func showSuccessAlert(message: String) {
        let alert = UIAlertController(title: "¡Éxito!", message: message, preferredStyle: .alert)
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
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - UITextViewDelegate
extension AddSubjectViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.textColor == .systemGray3 {
            textView.text = ""
            textView.textColor = .label
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.isEmpty {
            textView.text = "Ej. Límites, Derivadas, Integrales"
            textView.textColor = .systemGray3
        }
    }
}

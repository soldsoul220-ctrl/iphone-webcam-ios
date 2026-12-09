import SwiftUI

struct SetupView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Подключение"),
                        footer: Text("Проще всего: на компьютере откройте панель iPhone Webcam и наведите стандартную Камеру iPhone на QR-код. Приложение подключится само.")) {
                    TextField("Адрес сервера (https://…)", text: $model.serverURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                    TextField("Код комнаты", text: $model.room)
                        .textInputAutocapitalization(.characters)
                        .disableAutocorrection(true)
                }

                Section(header: Text("Камера")) {
                    Picker("Камера", selection: $model.camera) {
                        Text("Основная").tag("back")
                        Text("Фронтальная").tag("front")
                    }
                    .pickerStyle(.segmented)
                    Picker("Качество", selection: $model.quality) {
                        Text("480p").tag("480")
                        Text("720p").tag("720")
                        Text("1080p").tag("1080")
                    }
                    .pickerStyle(.segmented)
                }

                Section(header: Text("Экран во время работы"),
                        footer: Text("iOS останавливает камеру при блокировке экрана, и обойти это нельзя. Поэтому экран не блокируется, а гасится до чёрного (яркость 0): камера продолжает работать. Чтобы вернуть изображение, дважды коснитесь экрана.")) {
                    Picker("Гасить экран", selection: $model.autoDim) {
                        Text("Только вручную").tag(0)
                        Text("Через 5 с").tag(5)
                        Text("Через 10 с").tag(10)
                        Text("Через 30 с").tag(30)
                        Text("Через 60 с").tag(60)
                    }
                }

                Section {
                    Button(action: { model.start() }) {
                        Text("Начать трансляцию")
                            .frame(maxWidth: .infinity)
                            .font(.headline)
                    }
                }
            }
            .navigationTitle("iPhone Webcam")
        }
        .navigationViewStyle(.stack)
        .alert("Не удалось начать", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}

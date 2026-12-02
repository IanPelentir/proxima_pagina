# 📚 Próxima Página

Aplicativo mobile de curadoria literária e organização de leituras desenvolvido em **Flutter** para a disciplina de **Programação Mobile I** do **Instituto Federal de Educação, Ciência e Tecnologia de Rondônia (IFRO)**.

O **Próxima Página** permite que leitores e participantes de clubes do livro pesquisem obras reais na base da Open Library, salvem sugestões em uma estante pessoal na nuvem com justificativas de leitura, acompanhem o status de cada livro e recebam notificações push com lembretes de novos encontros.

---

## ✨ Funcionalidades Principais

* **Autenticação de Usuários (Firebase Auth):**
  * Cadastro de novas contas, login com e-mail e senha, persistência automática de sessão (`AuthGate`) e encerramento seguro (`logout`).
* **Busca de Livros em Tempo Real (API Open Library):**
  * Pesquisa por título ou autor consumindo a API pública da Open Library, exibindo capas, autores, ano de primeira publicação e tela de detalhes da obra.
* **Estante Pessoal na Nuvem — CRUD Completo (Cloud Firestore):**
  * **Create:** Adicionar livros à estante pessoal com status (`Para ler` ou `Lido`) e nota/justificativa personalizada.
  * **Read:** Listagem em tempo real ordenada pela última atualização (`updatedAt`), persistindo os dados entre sessões.
  * **Update:** Alteração rápida de status e edição de justificativas.
  * **Delete:** Remoção de obras da estante com caixa de diálogo de confirmação.
* **Notificações Push (Firebase Cloud Messaging — FCM):**
  * Solicitação de permissão em tempo de execução (`POST_NOTIFICATIONS` no Android 13+).
  * Tratamento de notificações nos três estados do aplicativo: primeiro plano (`onMessage` com `SnackBar`), segundo plano (`onMessageOpenedApp`) e aplicativo encerrado (`getInitialMessage`), redirecionando o usuário para a aba de pesquisa ao tocar no aviso.
  * Painel na tela de **Perfil** com status da permissão e exibição mascarada do token do dispositivo para testes seguros.
* **Segurança e Isolamento de Dados (`firestore.rules`):**
  * Regras de segurança no Cloud Firestore garantindo que cada usuário autenticado (`request.auth.uid`) leia, crie, edite e exclua exclusivamente os documentos da sua própria subcoleção (`users/{userId}/bookshelf/{entryId}`).

---

## 🛠️ Tecnologias Utilizadas

| Camada | Tecnologia / Pacote | Finalidade |
| :--- | :--- | :--- |
| **Framework & Linguagem** | Flutter & Dart | Interface declarativa multiplataforma e lógica de negócio |
| **Autenticação** | `firebase_auth` | Cadastro, login e gerenciamento de sessão por UID |
| **Banco de Dados** | `cloud_firestore` | Persistência em tempo real da estante pessoal na nuvem |
| **Notificações Push** | `firebase_messaging` | Recebimento e tratamento de mensagens push (FCM) |
| **Integração REST** | `http` | Consumo da [Open Library Search API](https://openlibrary.org/developers/api) |
| **Plataforma Alvo** | Android (API 33+) | Compatível com Google Play Services e permissões modernas |

---

## 🗄️ Modelagem de Dados (Cloud Firestore)

Os dados de cada leitor são isolados por UID na seguinte estrutura de subcoleção:

```text
users/{userId}/bookshelf/{entryId}
```

| Campo | Tipo | Mutabilidade | Descrição |
| :--- | :--- | :--- | :--- |
| `workKey` | `string` | Imutável | Identificador da obra na Open Library |
| `title` | `string` | Imutável | Título do livro (1 a 500 caracteres) |
| `authors` | `list<string>` | Imutável | Lista de autores da obra |
| `firstPublishYear` | `int \| null` | Imutável | Ano de primeira publicação |
| `coverId` | `int \| null` | Imutável | ID da capa na Open Library |
| `note` | `string` | Editável | Justificativa ou anotação pessoal (1 a 500 caracteres) |
| `status` | `string` | Editável | Estado da leitura (`"to_read"` ou `"read"`) |
| `createdAt` | `timestamp` | Imutável | Data/hora de criação gerada pelo servidor |
| `updatedAt` | `timestamp` | Editável | Data/hora da última atualização gerada pelo servidor |

---

## 📁 Estrutura do Projeto

```text
proxima_pagina/
├── android/                  # Configurações nativas Android (Manifest, Gradle, google-services.json)
├── lib/
│   ├── models/               # Modelos de dados (BookshelfEntry, BookSearchResult)
│   ├── screens/              # Telas (Login, Cadastro, Pesquisar, Detalhes, Minha Estante, Perfil)
│   ├── services/             # Serviços desacoplados (Auth, OpenLibrary, Bookshelf, NotificationService)
│   ├── app.dart              # Configuração de rotas, tema e controle de sessão (AuthGate)
│   └── main.dart             # Ponto de entrada, inicialização do Firebase e handler de background FCM
├── test/                     # Suíte de testes unitários e de widget (37 testes automatizados)
├── firestore.rules           # Regras de segurança e validação de esquema do Cloud Firestore
└── pubspec.yaml              # Dependências e metadados do projeto
```

---

## 🚀 Como Executar o Projeto

### Pré-requisitos

* [Flutter SDK](https://docs.flutter.dev/get-started/install) instalado e configurado.
* Emulador Android com **Google Play Services** ou dispositivo Android físico com depuração USB ativada.
* Projeto configurado no [Console do Firebase](https://console.firebase.google.com/) com **Authentication** (E-mail/Senha), **Cloud Firestore** e **Cloud Messaging** ativos.

### Passo a passo

1. **Clone o repositório e acesse a pasta do projeto:**

   ```bash
   git clone [https://github.com/IanPelentir/proxima_pagina.git](https://github.com/IanPelentir/proxima_pagina.git)
   cd proxima_pagina
   ```

2. **Instale as dependências do Flutter:**

   ```bash
   flutter pub get
   ```

3. **Configuração do Firebase (caso utilize seu próprio projeto Firebase):**
   * Adicione o arquivo `google-services.json` do seu aplicativo Android em `android/app/google-services.json`.
   * Publique o conteúdo do arquivo `firestore.rules` na aba **Regras** do Cloud Firestore no Console do Firebase.

4. **Execute o aplicativo no Android:**

   ```bash
   flutter run
   ```

---

## 🧪 Testes Automatizados e Qualidade de Código

O projeto conta com **37 testes automatizados** (unitários e de widget) cobrindo autenticação, parsing da API Open Library, operações CRUD da estante, formulários, permissões e eventos de notificação push.

Para rodar as verificações localmente:

```bash
# Verificar formatação do código
dart format --output=none --set-exit-if-changed .

# Análise estática
flutter analyze

# Executar toda a suíte de testes
flutter test
```

---

## 🔒 Boas Práticas de Segurança Adotadas

* **Isolamento por UID:** Nenhum usuário consegue consultar ou modificar livros cadastrados por outros usuários (`isOwner(userId)`).
* **Validação no Servidor (`firestore.rules`):** Campos obrigatórios, limites de caracteres, status permitidos (`to_read` / `read`), imutabilidade de metadados e timestamps do servidor (`request.time`) são validados diretamente pelo Firestore, com bloqueio padrão (`allow read, write: if false`) para qualquer outro caminho.
* **Proteção de Credenciais:** Tokens FCM não são impressos em logs (`print` / `debugPrint`) e são mascarados na interface gráfica para evitar exposição acidental.
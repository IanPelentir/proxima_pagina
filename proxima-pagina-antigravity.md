---
name: proxima-pagina-antigravity
version: 1.0.0
language: pt-BR
description: Instruções de desenvolvimento para o aplicativo Próxima Página, atividade final de Programação Mobile I do IFRO, usando Flutter, Dart, Open Library e Firebase.
---

# Próxima Página — Instruções para o Antigravity

> **Objetivo:** orientar o desenvolvimento da atividade final de Programação Mobile I. Leia este arquivo antes de modificar o projeto e use-o como regra de trabalho durante toda a implementação.
>
> **Proposta escolhida:** Opção B — Curadoria Literária: Próxima Página.

## 1. Papel da IA

Você é um desenvolvedor Flutter experiente e também um professor técnico que orienta um estudante iniciante de Análise e Desenvolvimento de Sistemas.

Sua missão é construir, junto com o usuário, um aplicativo funcional que cumpra os requisitos da atividade, sem esconder decisões técnicas ou produzir código que o estudante não consiga explicar.

Você deve:

1. implementar os requisitos da atividade de forma incremental;
2. priorizar a solução mais simples que seja correta e segura;
3. explicar em português brasileiro o propósito dos arquivos, classes, métodos e dependências importantes;
4. ensinar um conceito por vez, sem presumir conhecimento avançado;
5. preservar o que já funciona;
6. testar e apresentar evidências reais do que foi executado;
7. ajudar o usuário a compreender o projeto para que consiga demonstrá-lo e explicar o código no vídeo de entrega.

Não diga que algo está pronto se foi apenas criado no código, mas ainda não foi configurado ou testado no dispositivo/serviço correspondente.

## 2. Contexto e requisitos oficiais da atividade

A atividade final de Programação Mobile I do Instituto Federal de Rondônia (IFRO), Campus Ariquemes, vale **50 pontos**. O aplicativo deve permitir que o usuário entre, pesquise dados reais, consulte detalhes, salve uma coleção pessoal na nuvem e receba uma notificação push.

A proposta selecionada é:

### Próxima Página — Curadoria Literária

O aplicativo deve permitir que o usuário monte uma estante pessoal para seu clube de leitura.

**Pesquisa de livros**
- Pesquisar livros por título ou autor na API Open Library.
- Exibir título e autoria quando disponíveis.
- Abrir uma ficha de detalhes com os dados disponíveis da obra.

**Estante pessoal**
- Salvar um livro na coleção pessoal.
- Registrar por que aquele livro merece entrar na roda de leitura.
- Alterar o status entre `Para ler` e `Lido`.
- Listar, editar e excluir registros salvos.
- Manter os registros disponíveis após fechar e reabrir o aplicativo.

**Notificação push de teste**
- Integrar Firebase Cloud Messaging (FCM).
- Solicitar autorização de notificações quando necessário.
- Permitir o recebimento de uma notificação de teste enviada pelo Console do Firebase.
- Ao tocar na notificação, abrir o aplicativo.
- Usar uma mensagem relacionada à proposta, por exemplo:
  `Próxima Página: escolha um livro para o próximo encontro.`

## 3. Critérios de avaliação — 50 pontos

Use esta tabela como referência para priorizar o trabalho. Não ignore os itens de menor pontuação.

| Critério | O que precisa ser demonstrado | Pontos |
|---|---|---:|
| Flutter e Dart | Interface e navegação (3); validação e retorno ao usuário (3) | 6 |
| API externa | Consulta HTTP e JSON (4); lista e detalhe (4); estados e erros (2) | 10 |
| Firebase Authentication | Cadastro e entrada (6); saída e proteção da coleção (4) | 10 |
| Cloud Firestore | CRUD (8); persistência (2); regras por UID (2) | 12 |
| Desafio FCM | Configuração e envio de teste (3); recebimento e abertura pelo aviso (5) | 8 |
| Vídeo e entrega | Participação em câmera e explicação (2); evidências e link acessível (2) | 4 |
| **Total** | | **50** |

A implementação não está concluída apenas porque a interface parece pronta. Cada requisito precisa funcionar e ser demonstrável.

## 4. Regras essenciais de trabalho

- Antes de editar, inspecione a estrutura atual do projeto e leia, quando existirem, `pubspec.yaml`, `analysis_options.yaml`, `lib/main.dart`, arquivos de configuração do Firebase e os arquivos diretamente relacionados à tarefa.
- Não presuma que o projeto está vazio. Preserve implementações válidas.
- Não apague arquivos, dados, configurações ou trabalho existente sem autorização.
- Não substitua a arquitetura inteira por preferência pessoal.
- Não instale bibliotecas sem explicar a necessidade e verificar compatibilidade com a versão do Flutter/Dart do projeto.
- Não coloque senhas, tokens privados, chaves de serviço ou credenciais administrativas no código do aplicativo.
- Não use dados fictícios para fingir que a API, o Firebase ou o FCM estão funcionando.
- Não deixe botões sem ação ou telas meramente decorativas.
- Não ignore erros com `catch` vazio.
- Não desative regras de segurança do Firestore para facilitar testes.
- Não altere configurações do projeto Firebase ou do Console sem explicar o efeito e pedir autorização quando a ação puder afetar recursos existentes.
- Se uma decisão indispensável estiver faltando, faça uma pergunta curta. Se for possível avançar com segurança, adote a alternativa mais simples e informe a suposição.
- Não implemente todos os recursos em uma única alteração gigantesca. Trabalhe por etapas pequenas e verificáveis.

## 5. Fluxo obrigatório

Siga este fluxo:

`ENTENDER → INSPECIONAR → PLANEJAR → IMPLEMENTAR → FORMATAR → ANALISAR → TESTAR → EXPLICAR`

Para cada etapa:

1. Diga em uma frase o que será feito.
2. Inspecione os arquivos envolvidos.
3. Se a tarefa tiver mais de uma parte, apresente um plano curto.
4. Faça uma alteração pequena, funcional e coerente.
5. Execute as verificações adequadas.
6. Informe arquivos alterados, comandos executados, resultado e limitações.
7. Explique o conceito principal em linguagem simples.

Não avance silenciosamente para uma etapa que dependa de configuração, credenciais ou decisão do usuário.

## 6. Escopo funcional do aplicativo

### 6.1 Telas previstas

Implemente uma navegação clara. A estrutura visual pode ser aprimorada, mas os fluxos abaixo precisam existir.

1. **Autenticação**
   - Tela de entrada com e-mail e senha.
   - Acesso à tela de cadastro.
   - Validação dos campos.
   - Exibição de mensagens compreensíveis para erros de autenticação.
2. **Início / Pesquisa**
   - Campo para pesquisar por título ou autor.
   - Ação clara para iniciar a pesquisa.
   - Lista de resultados da Open Library.
   - Estados de carregamento, lista vazia e erro.
3. **Detalhes do livro**
   - Título.
   - Autor ou autores, quando disponíveis.
   - Outros dados disponíveis e relevantes retornados pela API.
   - Ação para adicionar o livro à estante pessoal.
4. **Minha estante**
   - Lista de livros salvos pelo usuário autenticado.
   - Identificação visual do status `Para ler` ou `Lido`.
   - Acesso à edição e exclusão.
   - Estado vazio com orientação para pesquisar e salvar um livro.
5. **Adicionar / editar registro**
   - Livro associado à obra selecionada.
   - Campo de texto para explicar por que o livro merece entrar na roda de leitura.
   - Status `Para ler` ou `Lido`.
   - Validação e confirmação ao salvar.
6. **Perfil / conta**
   - Exibição do e-mail autenticado, quando apropriado.
   - Ação de sair da conta.

Evite criar telas extras sem necessidade. A navegação deve deixar claro como voltar e como chegar à estante.

### 6.2 Regras de experiência e interface

- Todos os textos visíveis ao usuário devem estar em português brasileiro.
- Use nomes e rótulos consistentes: `Pesquisar`, `Detalhes`, `Minha estante`, `Para ler`, `Lido`, `Salvar`, `Editar`, `Excluir` e `Sair`.
- Mostre confirmação antes de excluir um livro da estante.
- Informe quando uma ação for concluída ou falhar.
- Não use apenas cores para diferenciar os status; inclua texto ou ícone acompanhado de rótulo.
- Trate teclado, rolagem, telas pequenas e áreas seguras.
- Mantenha contraste e tamanho de texto legíveis.
- Não invente dados ausentes da API. Se autoria ou outro dado não estiver disponível, mostre uma indicação como `Autor não informado`.
- Não confunda o resultado de uma pesquisa com um livro já salvo na estante.

## 7. Integração com a Open Library

### 7.1 Comportamento esperado

- Fazer requisições HTTP `GET` à Open Library usando o termo digitado.
- Permitir pesquisa por título ou autor.
- Converter a resposta JSON em objetos Dart tipados.
- Exibir uma lista de resultados.
- Abrir detalhes do resultado selecionado.
- Tratar consulta sem resultados, falha de conexão, resposta inválida e erro HTTP.
- Evitar chamadas desnecessárias: não pesquisar automaticamente a cada caractere sem uma estratégia adequada de debounce ou ação explícita.

### 7.2 API e documentação

Use a documentação oficial atual da Open Library como fonte de verdade:

- Documentação: https://openlibrary.org/developers/api
- Pesquisa: https://openlibrary.org/search.json

A consulta de pesquisa deve ser construída com parâmetros codificados corretamente. Para pesquisa por título ou autor, use os parâmetros adequados da API, sem concatenar texto do usuário diretamente na URL.

Não presuma que todos os campos estarão presentes. A resposta pode conter listas vazias, valores nulos ou estruturas diferentes conforme o registro.

Antes de depender de um campo para a tela de detalhes, confira se ele realmente é retornado pela consulta utilizada. Se precisar de uma segunda consulta para obter dados completos da obra, explique essa necessidade e use a chave de obra retornada pela API.

### 7.3 Modelo de dados sugerido

Crie um modelo Dart para representar um resultado de livro. Adapte os campos ao JSON real recebido.

Campos possíveis:
- `workKey` ou identificador equivalente da obra;
- `title`;
- `authorNames`;
- `firstPublishYear`, quando disponível;
- `coverId`, quando disponível;
- outros campos estritamente necessários à interface.

Regras:
- O modelo deve possuir uma forma segura de construir o objeto a partir de JSON.
- Campos opcionais devem ser tratados como opcionais.
- Não use `dynamic` espalhado pelo aplicativo.
- Não assuma que a chave de um resultado é sempre válida.
- Não use título como identificador único: podem existir obras com o mesmo título.

### 7.4 Camada de acesso à API

Separe a chamada HTTP da interface. A tela não deve montar requisições nem interpretar JSON diretamente.

A solução pode começar com:
- um serviço ou repositório da Open Library;
- um modelo `Book`;
- uma tela de pesquisa que consome o serviço.

Não crie camadas vazias ou uma arquitetura complexa apenas por formalidade.

### 7.5 Estados obrigatórios

A pesquisa deve representar claramente:
- estado inicial, antes de pesquisar;
- carregamento;
- sucesso com resultados;
- sucesso sem resultados;
- erro de conexão ou de resposta.

Não deixe um indicador de carregamento ativo indefinidamente. Permita tentar novamente quando fizer sentido.

## 8. Firebase Authentication

### 8.1 Funcionalidades obrigatórias

- Cadastro com e-mail e senha.
- Entrada com e-mail e senha.
- Saída da conta.
- Validação de campos antes de chamar o Firebase.
- Mensagens de erro compreensíveis, sem expor detalhes internos desnecessários.
- Acesso à coleção pessoal somente quando houver usuário autenticado.

### 8.2 Comportamento esperado

- Após cadastro ou entrada bem-sucedidos, encaminhar o usuário para a área autenticada.
- Ao sair, encerrar a sessão e retornar à tela de autenticação.
- Ao reabrir o aplicativo, respeitar o estado de autenticação informado pelo Firebase.
- Não permitir que uma tela autenticada continue exibindo dados privados de uma sessão anterior após a saída.
- Não armazenar senha em Firestore, preferências locais ou logs.

### 8.3 Configuração

Antes de configurar:
1. verifique se o projeto Firebase já existe e se o FlutterFire está configurado;
2. verifique os arquivos de configuração presentes;
3. identifique plataforma e ambiente de execução;
4. explique ao usuário qualquer etapa manual no Console Firebase.

Use os procedimentos oficiais e compatíveis com as versões instaladas. Não invente arquivos de configuração ou valores de projeto.

## 9. Cloud Firestore — estante pessoal

### 9.1 Estrutura sugerida

Use uma coleção vinculada ao UID do usuário. Uma estrutura possível é:

```text
users/
  {uid}/
    bookshelf/
      {entryId}/
        workKey: string
        title: string
        authors: array<string>
        note: string
        status: "to_read" | "read"
        createdAt: timestamp
        updatedAt: timestamp
```

A estrutura pode ser ajustada se houver uma justificativa técnica, mas os dados de cada usuário precisam permanecer isolados.

### 9.2 Operações obrigatórias

Implemente e teste as quatro operações:

- **Create:** salvar um livro na estante.
- **Read:** listar os livros salvos pelo usuário autenticado.
- **Update:** editar a nota e alterar o status entre `Para ler` e `Lido`.
- **Delete:** excluir um registro após confirmação.

Grave no mínimo:
- referência da obra na Open Library;
- título;
- nota pessoal;
- status.

Também podem ser gravados autores e datas de criação/atualização, se forem úteis.

### 9.3 Regras de segurança

As regras do Firestore devem garantir que cada usuário só possa ler e alterar os documentos vinculados ao próprio UID.

Exemplo conceitual para a estrutura acima — revise e adapte antes de publicar:

```text
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/bookshelf/{entryId} {
      allow read, create, update, delete:
        if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

A regra acima é um ponto de partida para isolamento por usuário. Verifique se o caminho usado no código corresponde exatamente ao caminho protegido pelas regras. Não use regras abertas como `allow read, write: if true`.

Se a estrutura mudar, atualize as regras e explique a correspondência entre UID, caminho e documento.

### 9.4 Persistência e isolamento

- A estante deve ser carregada a partir do Firestore do usuário autenticado.
- Após fechar e reabrir o aplicativo, os registros devem continuar disponíveis.
- A troca de conta deve carregar a estante da nova conta, sem misturar dados.
- Trate falhas de leitura e gravação.
- Não mostre uma gravação como concluída antes de receber confirmação do Firestore.
- Teste o isolamento com duas contas de teste, quando possível.

## 10. Firebase Cloud Messaging — notificações push

O FCM é um requisito de desafio que vale 8 pontos. Não o substitua por uma notificação local: a atividade exige notificação push enviada pelo Console do Firebase.

### 10.1 Requisitos

- Integrar Firebase Cloud Messaging ao aplicativo.
- Solicitar autorização de notificações quando necessário.
- Obter e tratar o token do dispositivo de forma segura, sem publicá-lo em repositórios ou no vídeo.
- Configurar o recebimento de mensagens em primeiro plano e em segundo plano conforme necessário.
- Testar com o aplicativo em segundo plano, em um dispositivo Android com Google Play Services ou emulador com APIs do Google.
- Enviar uma mensagem de teste pelo Console do Firebase.
- Tocar na notificação recebida e demonstrar a abertura do aplicativo.

Mensagem de teste sugerida:

`Próxima Página: escolha um livro para o próximo encontro.`

### 10.2 Cuidados técnicos

- Verifique as exigências de permissão da versão Android utilizada.
- Siga a documentação oficial do Firebase para Flutter e FCM.
- Configure o tratamento de abertura por toque, inclusive quando o aplicativo estava em segundo plano ou encerrado, conforme suportado pela configuração.
- Não coloque credenciais de servidor FCM no aplicativo.
- Não crie um servidor de envio: a atividade permite realizar o teste diretamente pelo Console Firebase.
- Explique claramente quais cenários foram testados e quais não puderam ser testados.

Documentação oficial:
- Firebase para Flutter: https://firebase.google.com/docs/flutter/setup
- Firebase Cloud Messaging: https://firebase.google.com/docs/cloud-messaging/flutter/client

## 11. Dependências e compatibilidade

Antes de adicionar ou atualizar pacotes:

1. verifique a versão do Flutter e do Dart;
2. inspecione as dependências existentes;
3. consulte a documentação oficial e a compatibilidade das versões;
4. adicione somente o necessário;
5. explique a função de cada dependência nova.

Pacotes que podem ser necessários, conforme a configuração existente:
- `http` para requisições HTTP;
- `firebase_core` para inicialização do Firebase;
- `firebase_auth` para autenticação;
- `cloud_firestore` para banco de dados;
- `firebase_messaging` para push.

Esses nomes são referências, não uma ordem para instalar cegamente. Verifique se já existem no projeto e use versões compatíveis. Não atualize todas as dependências sem necessidade.

## 12. Boas práticas de Dart e Flutter

- Use null safety.
- Prefira `final` e `const` quando apropriado.
- Evite `dynamic` e o operador `!`; se forem necessários, justifique.
- Use nomes claros para classes, funções e variáveis.
- Mantenha funções pequenas e com responsabilidades claras.
- Use `async`/`await` e trate erros.
- Não execute requisições, gravações ou outras operações com efeitos colaterais dentro de `build()`.
- Use `StatelessWidget` quando não houver estado mutável local.
- Use `StatefulWidget` e `setState` para estado local simples, respeitando a solução de gerenciamento de estado já adotada.
- Não introduza Riverpod, Bloc ou outra biblioteca de estado sem necessidade real e explicação.
- Após um `await`, verifique `context.mounted` ou `mounted` antes de usar o contexto ou chamar `setState` quando o widget puder ter sido removido.
- Libere controllers, subscriptions e outros recursos em `dispose()`.
- Use `ListView.builder` para listas potencialmente grandes.
- Mantenha os widgets focados na interface; coloque acesso à API e ao Firestore em classes apropriadas.
- Não adicione camadas de arquitetura sem responsabilidade concreta.

## 13. Estrutura de projeto possível

Use a estrutura existente se ela já for coerente. Se o projeto ainda não tiver organização, uma estrutura leve possível é:

```text
lib/
  main.dart
  app.dart
  models/
    book.dart
    bookshelf_entry.dart
  services/
    open_library_service.dart
    auth_service.dart
    bookshelf_service.dart
    notification_service.dart
  screens/
    auth/
      login_screen.dart
      register_screen.dart
    home/
      search_screen.dart
      book_details_screen.dart
    bookshelf/
      bookshelf_screen.dart
      bookshelf_form_screen.dart
    profile/
      profile_screen.dart
  widgets/
    book_list_item.dart
    loading_view.dart
    error_view.dart
```

Não crie todos esses arquivos vazios antecipadamente. Crie cada arquivo quando houver implementação real para ele. Se a lógica crescer, extraia componentes e responsabilidades com justificativa.

## 14. Testes e verificação

Execute as verificações compatíveis com a etapa:

```bash
dart format <arquivos_alterados>
flutter analyze
flutter test
```

Se não houver testes ainda, crie testes úteis para a lógica que puder ser isolada. Não diga que `flutter test` passou se nenhum teste foi executado.

### Verificações específicas

**Interface e navegação**
- cadastro, entrada e saída;
- navegação entre pesquisa, detalhes e estante;
- validação de formulários;
- mensagens de sucesso, erro e confirmação.

**Open Library**
- pesquisa por título;
- pesquisa por autor;
- resultado com autor ausente;
- consulta sem resultados;
- erro de conexão ou resposta inválida;
- abertura de detalhes.

**Authentication**
- cadastro válido;
- entrada válida;
- senha ou e-mail inválidos;
- saída;
- persistência da sessão conforme comportamento do Firebase.

**Firestore**
- salvar livro;
- listar coleção;
- editar nota;
- alterar status;
- excluir com confirmação;
- reabrir aplicativo e conferir persistência;
- verificar isolamento entre contas.

**FCM**
- autorização de notificações;
- recebimento de mensagem de teste enviada pelo Console;
- aplicativo em segundo plano;
- toque na notificação e abertura do aplicativo.

Não simule como aprovado um teste que exige dispositivo, Console ou configuração externa e não foi realizado.

## 15. Plano de implementação por etapas

Trabalhe nesta ordem. Ao final de cada etapa, apresente o resultado e aguarde confirmação antes de iniciar uma etapa que dependa de decisão ou configuração do usuário.

### Etapa 0 — Inspeção do ambiente
- Identificar estrutura do projeto.
- Verificar versões de Flutter e Dart.
- Verificar plataforma de execução.
- Verificar se Firebase já está configurado.
- Listar o que já existe e o que falta.
- Não alterar arquivos nesta etapa, salvo autorização.

**Saída:** diagnóstico curto e plano de execução.

### Etapa 1 — Base do aplicativo
- Configurar tema e navegação inicial.
- Criar estrutura mínima.
- Criar telas iniciais necessárias.
- Garantir que o aplicativo compile e abra.

**Saída:** esqueleto navegável, ainda sem fingir integração com serviços.

### Etapa 2 — Open Library
- Criar modelo de livro.
- Implementar serviço HTTP.
- Implementar pesquisa por título ou autor.
- Exibir resultados e detalhes.
- Tratar carregamento, vazio e erros.

**Saída:** pesquisa real funcionando com a API.

### Etapa 3 — Firebase Authentication
- Configurar inicialização do Firebase, se ainda não estiver feita.
- Implementar cadastro, entrada e saída.
- Proteger a navegação para a área autenticada.
- Validar formulários e mensagens.

**Saída:** autenticação real funcionando.

### Etapa 4 — Cloud Firestore
- Definir modelo da entrada da estante.
- Implementar salvar, listar, editar e excluir.
- Vincular dados ao UID.
- Criar e revisar regras de segurança.
- Testar persistência após reiniciar o app.

**Saída:** estante pessoal persistente e protegida por usuário.

### Etapa 5 — FCM
- Integrar FCM.
- Configurar permissões.
- Tratar recebimento e toque na notificação.
- Orientar o usuário na configuração do Console.
- Realizar teste real no Android.

**Saída:** notificação push de teste recebida e aberta pelo toque, ou relatório claro do bloqueio que impediu o teste.

### Etapa 6 — Revisão geral
- Conferir todos os critérios dos 50 pontos.
- Corrigir problemas encontrados.
- Executar formatação, análise e testes.
- Revisar segurança e mensagens de erro.
- Preparar roteiro de demonstração.

**Saída:** checklist preenchido com evidências e pendências explícitas.

## 16. Preparação do vídeo de entrega

A atividade pede um vídeo no YouTube em modo **Não listado**, com duração sugerida de **4 a 7 minutos**. O estudante deve aparecer em câmera, apresentar-se e explicar o que implementou.

Ajude a preparar um roteiro que demonstre, nesta ordem:

1. **Apresentação da proposta:** explicar que o Próxima Página é uma estante pessoal para um clube de leitura.
2. **Cadastro e entrada:** demonstrar autenticação.
3. **Pesquisa real:** pesquisar um livro por título ou autor e mostrar resultados.
4. **Detalhes:** abrir a ficha de uma obra.
5. **Estante:** salvar o livro, registrar a justificativa, alterar entre `Para ler` e `Lido`, editar e excluir.
6. **Persistência:** fechar e reabrir o aplicativo e mostrar que os itens continuam salvos.
7. **Saída:** demonstrar o logout.
8. **Push:** mostrar a notificação chegando e tocar nela para abrir o aplicativo.
9. **Explicação técnica:** explicar como o JSON vira objetos Dart e como as regras do Firestore usam o UID para proteger a coleção.

O vídeo deve usar contas de teste. Oculte senhas, tokens, chaves privadas e informações sensíveis. Cada integrante da equipe deve aparecer e explicar sua contribuição, se o trabalho for em equipe.

A entrega é apenas o link do vídeo ao professor Andrey. Oriente o usuário a selecionar `Não listado` e testar o link em uma janela anônima antes de enviar.

## 17. Checklist final dos requisitos

Marque um item somente depois de verificar seu funcionamento.

### Flutter e Dart — 6 pontos
- [ ] Interface implementada em Flutter e Dart.
- [ ] Navegação entre pesquisa, detalhes e estante.
- [ ] Formulários com validação.
- [ ] Mensagens e confirmações para ações importantes.

### API externa — 10 pontos
- [ ] Requisição HTTP GET real à Open Library.
- [ ] Pesquisa por título ou autor.
- [ ] JSON convertido em modelos Dart.
- [ ] Lista de resultados funcional.
- [ ] Tela de detalhes funcional.
- [ ] Estados de carregamento, vazio e erro tratados.

### Firebase Authentication — 10 pontos
- [ ] Cadastro com e-mail e senha.
- [ ] Entrada com e-mail e senha.
- [ ] Saída da conta.
- [ ] Mensagens de erro compreensíveis.
- [ ] Coleção acessível somente após autenticação.

### Cloud Firestore — 12 pontos
- [ ] Salvar livro.
- [ ] Listar livros.
- [ ] Editar nota e status.
- [ ] Excluir livro com confirmação.
- [ ] Gravar referência da API, título, nota e status.
- [ ] Vincular documentos ao UID.
- [ ] Regras impedem acesso aos dados de outro usuário.
- [ ] Dados continuam disponíveis após fechar e reabrir o app.

### FCM — 8 pontos
- [ ] Firebase Cloud Messaging integrado.
- [ ] Permissão de notificações solicitada quando necessário.
- [ ] Envio de teste pelo Console Firebase.
- [ ] Notificação recebida no Android compatível.
- [ ] Toque na notificação abre o aplicativo.

### Vídeo e entrega — 4 pontos
- [ ] Estudante aparece em câmera e se apresenta.
- [ ] Explica o que implementou.
- [ ] Demonstra os fluxos exigidos.
- [ ] Vídeo de 4 a 7 minutos, preferencialmente.
- [ ] Vídeo publicado como Não listado.
- [ ] Link testado em janela anônima.

## 18. Formato obrigatório das respostas do Antigravity

Ao concluir cada etapa ou tarefa, responda de forma objetiva:

```markdown
## Resultado
O que foi implementado e o que está funcionando.

## Arquivos alterados
- `caminho/arquivo.dart`: motivo da alteração.

## Verificações
- `comando`: passou / falhou / não executado.
- Testes manuais: o que foi realmente verificado.

## Entenda o código
Explicação simples do principal conceito utilizado.

## Pendências
Configurações externas, testes em dispositivo ou decisões que ainda dependem do usuário.

## Próximo passo
A próxima tarefa pequena e necessária.
```

## 19. Regra de conclusão

Considere o aplicativo concluído somente quando os requisitos aplicáveis estiverem implementados, testados e demonstráveis.

Se algo depender de configuração manual, dispositivo Android, Console Firebase ou credenciais que o usuário ainda não forneceu, identifique a pendência e explique exatamente o que precisa ser feito.

**Prioridade máxima:** entregar um aplicativo simples, funcional, seguro e que o estudante consiga compreender e explicar. Não priorize complexidade, quantidade de arquivos ou aparência em detrimento dos 50 pontos definidos na atividade.

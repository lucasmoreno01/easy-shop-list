# Easy Shop List

Aplicativo Flutter para Android e iOS para organizar listas de compras. Permite criar listas, adicionar produtos com quantidade e preço opcional, marcar produtos como comprados e mover listas excluídas para a lixeira.

## Funcionalidades

- Criar, renomear e excluir listas.
- Restaurar listas excluídas por até 30 dias.
- Adicionar produtos com quantidade e preço em reais.
- Marcar produtos como comprados; o nome fica tachado.
- Alternar entre tema claro e escuro.
- Apagar os dados do aplicativo pelas configurações.

## Tecnologias e dados

- **Flutter** para as telas e a execução em Android e iOS.
- **Riverpod** para estado e viewmodels organizados por funcionalidade.
- **SQLite (`sqflite`)** para salvar listas, produtos e a preferência de tema.

Os dados permanecem no dispositivo e não são sincronizados com uma conta ou servidor. Dados de instalações antigas que ainda não foram migrados para SQLite não serão importados automaticamente.

## Memória, bateria e desempenho

- **Memória:** a tela de produtos carrega 10 produtos por página e busca mais conforme a rolagem. As telas usam listas que criam os elementos visuais conforme necessário, e os formulários descartam seus controllers ao serem fechados.
- **Bateria:** o app não mantém sincronização, localização ou tarefas periódicas em segundo plano. O banco é acessado durante ações do usuário e ao carregar as telas. Listas expiradas são removidas ao carregar as listas ou a lixeira.
- **Desempenho:** SQLite consulta produtos em páginas e calcula contagens e totais no banco. As operações são assíncronas, sem espera por rede. A paginação reduz a quantidade de produtos carregados de uma vez.


## Executar localmente

Com o Flutter instalado:

```bash
flutter pub get
flutter run
```

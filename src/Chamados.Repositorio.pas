unit Chamados.Repositorio;

{
  Repositorio de clientes e chamados em memoria.

  Representa o "sistema de negocio" ja existente em Delphi. Num caso real,
  aqui estariam consultas FireDAC a um banco, regras de negocio, servicos
  REST internos, etc.

  Esta unit nao conhece IA nem o SmartCore AI.
}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  Chamados.Modelo;

type
  TChamadoRepositorio = class
  private
    FClientes: TList<TCliente>;
    FChamados: TObjectList<TChamado>;
    procedure CriarCliente(AId: Integer; const ANome, APlano: string;
      AContratoAtivo: Boolean; AClienteDesde, AChamadosNoAno: Integer);
    procedure CriarChamado(AClienteId: Integer; const AAssunto, ADescricao: string);
    procedure CarregarDadosDeExemplo;
  public
    constructor Create;
    destructor Destroy; override;

    function BuscarCliente(AId: Integer): TCliente;
    property Chamados: TObjectList<TChamado> read FChamados;
  end;

/// Instancia unica do repositorio, compartilhada por toda a aplicacao.
function Repositorio: TChamadoRepositorio;

implementation

var
  FRepositorio: TChamadoRepositorio;

function Repositorio: TChamadoRepositorio;
begin
  Result := FRepositorio;
end;

constructor TChamadoRepositorio.Create;
begin
  inherited Create;
  FClientes := TList<TCliente>.Create;
  FChamados := TObjectList<TChamado>.Create(True);
  CarregarDadosDeExemplo;
end;

destructor TChamadoRepositorio.Destroy;
begin
  FChamados.Free;
  FClientes.Free;
  inherited;
end;

procedure TChamadoRepositorio.CriarCliente(AId: Integer; const ANome,
  APlano: string; AContratoAtivo: Boolean; AClienteDesde, AChamadosNoAno: Integer);
var
  Cliente: TCliente;
begin
  Cliente.Id := AId;
  Cliente.Nome := ANome;
  Cliente.Plano := APlano;
  Cliente.ContratoAtivo := AContratoAtivo;
  Cliente.ClienteDesde := AClienteDesde;
  Cliente.ChamadosNoAno := AChamadosNoAno;
  FClientes.Add(Cliente);
end;

procedure TChamadoRepositorio.CriarChamado(AClienteId: Integer;
  const AAssunto, ADescricao: string);
var
  Chamado: TChamado;
begin
  Chamado := TChamado.Create;
  Chamado.Id := 1001 + FChamados.Count;
  Chamado.ClienteId := AClienteId;
  Chamado.Assunto := AAssunto;
  Chamado.Descricao := ADescricao;
  FChamados.Add(Chamado);
end;

function TChamadoRepositorio.BuscarCliente(AId: Integer): TCliente;
var
  Cliente: TCliente;
begin
  for Cliente in FClientes do
    if Cliente.Id = AId then
      Exit(Cliente);
  raise Exception.CreateFmt('Cliente %d não encontrado', [AId]);
end;

procedure TChamadoRepositorio.CarregarDadosDeExemplo;
begin
  CriarCliente(1, 'Padaria Pão Quente', 'Premium', True, 2019, 2);
  CriarCliente(2, 'Auto Peças Silva', 'Básico', True, 2023, 7);
  CriarCliente(3, 'Clínica Bem Viver', 'Premium', True, 2021, 1);
  CriarCliente(4, 'Mercado Bom Preço', 'Básico', False, 2020, 4);

  CriarChamado(1, 'Sistema não emite nota fiscal',
    'Bom dia. Desde ontem à tarde o sistema trava na hora de emitir a nota ' +
    'fiscal e mostra a mensagem "Rejeição 539: duplicidade de NF-e". Já ' +
    'reiniciei o computador e o problema continua. Estamos com fila no ' +
    'caixa e sem conseguir faturar. Preciso de ajuda com urgência!');

  CriarChamado(2, 'Cobrança em duplicidade',
    'Olá, recebi dois boletos da mensalidade de outubro, os dois com o ' +
    'mesmo valor e vencimento no dia 10. Paguei um deles ontem. Podem ' +
    'confirmar o pagamento e cancelar o outro boleto? Não quero ficar ' +
    'com pendência no cadastro.');

  CriarChamado(3, 'Dúvida sobre módulo de agendamento',
    'Boa tarde! Vi no site que vocês têm um módulo de agendamento online ' +
    'para pacientes. Gostaria de saber quanto custa, se funciona junto ' +
    'com o sistema que já usamos e quanto tempo leva para instalar. Não ' +
    'tenho pressa, é para o planejamento do ano que vem.');

  CriarChamado(4, 'Alterar e-mail do responsável',
    'Precisamos trocar o e-mail do responsável financeiro no cadastro da ' +
    'empresa. O atual é de um funcionário que saiu. O novo e-mail é ' +
    'financeiro@mercadobompreco.example. Obrigado.');

  CriarChamado(2, 'Relatório de vendas muito lento',
    'O relatório de vendas por período está demorando quase dez minutos ' +
    'para abrir quando escolho o ano inteiro. No mês passado abria em ' +
    'poucos segundos. Não impede o trabalho, mas atrapalha o fechamento ' +
    'que fazemos toda sexta-feira.');
end;

initialization
  FRepositorio := TChamadoRepositorio.Create;

finalization
  FRepositorio.Free;

end.

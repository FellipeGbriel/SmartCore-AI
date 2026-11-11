program CentralChamados;

uses
  System.StartUpCopy,
  FMX.Forms,
  Principal in 'Principal.pas' {frmPrincipal},
  Chamados.Modelo in 'Chamados.Modelo.pas',
  Chamados.Repositorio in 'Chamados.Repositorio.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TfrmPrincipal, frmPrincipal);
  Application.Run;
end.

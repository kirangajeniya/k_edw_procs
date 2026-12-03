-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboFICC_S_CLAIMANT_SP

create procedure [sp_MSdel_dboFICC_S_CLAIMANT_SP]
  @pkc1 varchar(16),
  @pkc2 varchar(12),
  @pkc3 numeric(3,0)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[FICC_S_CLAIMANT_SP]    where [CLAIMNO] = @pkc1
  and [CLIENTCD] = @pkc2
  and [CLIENTSEQ] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[CLIENTCD] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[CLIENTSEQ] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_CLAIMANT_SP]', @param2=@primarykey_text    End
end  

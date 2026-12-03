-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboFICC_S_CAMMT

create procedure [sp_MSdel_dboFICC_S_CAMMT]
  @pkc1 varchar(16)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[FICC_S_CAMMT]    where [CLAIMNO] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_CAMMT]', @param2=@primarykey_text    End
end  

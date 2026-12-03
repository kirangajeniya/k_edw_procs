-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboFICC_S_CLAIMITEM

create procedure [sp_MSdel_dboFICC_S_CLAIMITEM]
  @pkc1 varchar(16)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[FICC_S_CLAIMITEM]    where [CLAIMNO] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_CLAIMITEM]', @param2=@primarykey_text    End
end  

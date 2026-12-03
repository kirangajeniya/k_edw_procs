-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboICLMCLCD

create procedure [sp_MSdel_dboICLMCLCD]
  @pkc1 varchar(6)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[ICLMCLCD]    where [ICLCC_CLM_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[ICLCC_CLM_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[ICLMCLCD]', @param2=@primarykey_text    End
end  

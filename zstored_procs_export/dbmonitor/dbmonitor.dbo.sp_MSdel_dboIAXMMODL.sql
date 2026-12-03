-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIAXMMODL

create procedure [sp_MSdel_dboIAXMMODL]
  @pkc1 varchar(20)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IAXMMODL]    where [IAXMD_MODEL] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXMD_MODEL] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMMODL]', @param2=@primarykey_text    End
end  

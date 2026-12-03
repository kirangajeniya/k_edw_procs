-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIAXMMCTP

create procedure [sp_MSdel_dboIAXMMCTP]
  @pkc1 varchar(4)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IAXMMCTP]    where [IAXMT_TP] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXMT_TP] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMMCTP]', @param2=@primarykey_text    End
end  

-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIAXMBRCH

create procedure [sp_MSdel_dboIAXMBRCH]
  @pkc1 varchar(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IAXMBRCH]    where [IAXBR_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXBR_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMBRCH]', @param2=@primarykey_text    End
end  

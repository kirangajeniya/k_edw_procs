-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIAXMBKCD

create procedure [sp_MSdel_dboIAXMBKCD]
  @pkc1 varchar(3),
  @pkc2 varchar(4)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IAXMBKCD]    where [IAXBK_ID] = @pkc1
  and [IAXBK_ACC_CUR] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXBK_ID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IAXBK_ACC_CUR] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMBKCD]', @param2=@primarykey_text    End
end  

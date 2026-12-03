-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIDM_U_USER

create procedure [sp_MSdel_dboIDM_U_USER]
  @pkc1 varchar(40)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IDM_U_USER]    where [USER_ID] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[USER_ID] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IDM_U_USER]', @param2=@primarykey_text    End
end  

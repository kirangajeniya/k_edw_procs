-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIDM_H_USER

create procedure [sp_MSdel_dboIDM_H_USER]
  @pkc1 varchar(40),
  @pkc2 numeric(5,0)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IDM_H_USER]    where [USER_ID] = @pkc1
  and [MOD_COUNT] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[USER_ID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[MOD_COUNT] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IDM_H_USER]', @param2=@primarykey_text    End
end  

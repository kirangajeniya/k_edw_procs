-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboFIC_CURRENCY_EXCHRT

create procedure [sp_MSdel_dboFIC_CURRENCY_EXCHRT]
  @pkc1 varchar(4),
  @pkc2 numeric(6,0),
  @pkc3 numeric(6,0)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[FIC_CURRENCY_EXCHRT]    where [CREX_CURR_CD] = @pkc1
  and [CREX_FROM_DT] = @pkc2
  and [CREX_TO_DT] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CREX_CURR_CD] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[CREX_FROM_DT] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[CREX_TO_DT] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FIC_CURRENCY_EXCHRT]', @param2=@primarykey_text    End
end  

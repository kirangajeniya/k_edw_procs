-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIAXMMCCD

create procedure [sp_MSdel_dboIAXMMCCD]
  @pkc1 varchar(4),
  @pkc2 varchar(4)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IAXMMCCD]    where [IAXMC_TP] = @pkc1
  and [IAXMC_CD] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXMC_TP] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IAXMC_CD] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMMCCD]', @param2=@primarykey_text    End
end  

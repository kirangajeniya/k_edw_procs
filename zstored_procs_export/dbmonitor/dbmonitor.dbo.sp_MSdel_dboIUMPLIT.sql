-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIUMPLIT

create procedure [sp_MSdel_dboIUMPLIT]
  @pkc1 varchar(16),
  @pkc2 varchar(3),
  @pkc3 varchar(12),
  @pkc4 varchar(2),
  @pkc5 varchar(4)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IUMPLIT]    where [IUWPI_POL_NO] = @pkc1
  and [IUWPI_POL_ENDT_NO] = @pkc2
  and [IUWPI_ACC_CD] = @pkc3
  and [IUWPI_INST_NO] = @pkc4
  and [IUWPI_PREM_CURR] = @pkc5
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWPI_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_ACC_CD] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_INST_NO] = ' + convert(nvarchar(100),@pkc4,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWPI_PREM_CURR] = ' + convert(nvarchar(100),@pkc5,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPLIT]', @param2=@primarykey_text    End
end  

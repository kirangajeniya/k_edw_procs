-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIUMPL4P

create procedure [sp_MSdel_dboIUMPL4P]
  @pkc1 varchar(16),
  @pkc2 varchar(3),
  @pkc3 varchar(6),
  @pkc4 varchar(4)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IUMPL4P]    where [IUWP4_POL_NO] = @pkc1
  and [IUWP4_POL_ENDT_NO] = @pkc2
  and [IUWP4_COVG_CD] = @pkc3
  and [IUWP4_PREM_CURR] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP4_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_COVG_CD] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_PREM_CURR] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL4P]', @param2=@primarykey_text    End
end  

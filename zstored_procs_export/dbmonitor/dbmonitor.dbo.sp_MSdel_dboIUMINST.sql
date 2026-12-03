-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSdel_dboIUMINST

create procedure [sp_MSdel_dboIUMINST]
  @pkc1 varchar(16),
  @pkc2 varchar(3),
  @pkc3 varchar(2)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
 delete [FGEN_SG].[IUMINST]    where [IUWP1_POL_NO] = @pkc1
  and [IUWP1_POL_ENDT_NO] = @pkc2
  and [IUWP1_INST_NO] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP1_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP1_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP1_INST_NO] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMINST]', @param2=@primarykey_text    End
end  

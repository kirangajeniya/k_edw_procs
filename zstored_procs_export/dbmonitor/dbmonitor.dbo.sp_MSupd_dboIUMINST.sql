-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMINST

create procedure [sp_MSupd_dboIUMINST]
  @c1 varchar(16) = NULL,
  @c2 varchar(3) = NULL,
  @c3 varchar(2) = NULL,
  @c4 numeric(6,0) = NULL,
  @c5 numeric(11,7) = NULL,
  @c6 varchar(4) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(3) = NULL,
  @pkc3 varchar(2) = NULL,
  @bitmap binary(1)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4)  begin 
update [FGEN_SG].[IUMINST] set
  [IUWP1_POL_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IUWP1_POL_NO] end,
  [IUWP1_POL_ENDT_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWP1_POL_ENDT_NO] end,
  [IUWP1_INST_NO] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP1_INST_NO] end,
  [IUWP1_INST_DT] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP1_INST_DT] end,
  [IUWP1_INST_PER] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP1_INST_PER] end,
  [IUWP1_PAY_MTD] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP1_PAY_MTD] end   where [IUWP1_POL_NO] = @pkc1
  and [IUWP1_POL_ENDT_NO] = @pkc2
  and [IUWP1_INST_NO] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP1_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP1_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP1_INST_NO] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMINST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMINST] set
  [IUWP1_INST_DT] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP1_INST_DT] end,
  [IUWP1_INST_PER] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP1_INST_PER] end,
  [IUWP1_PAY_MTD] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP1_PAY_MTD] end   where [IUWP1_POL_NO] = @pkc1
  and [IUWP1_POL_ENDT_NO] = @pkc2
  and [IUWP1_INST_NO] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP1_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP1_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP1_INST_NO] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMINST]', @param2=@primarykey_text   End
end 
end 

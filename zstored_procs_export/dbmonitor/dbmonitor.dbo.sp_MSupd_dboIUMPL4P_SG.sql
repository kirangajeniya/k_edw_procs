-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMPL4P_SG

create procedure [sp_MSupd_dboIUMPL4P_SG]
  @c1 varchar(16) = NULL,
  @c2 varchar(3) = NULL,
  @c3 varchar(6) = NULL,
  @c4 numeric(2,0) = NULL,
  @c5 varchar(6) = NULL,
  @c6 varchar(6) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(3) = NULL,
  @pkc3 varchar(6) = NULL,
  @bitmap binary(1)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4)  begin 
update [FGEN_SG].[IUMPL4P_SG] set
  [IUWP4_POL_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IUWP4_POL_NO] end,
  [IUWP4_POL_ENDT_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWP4_POL_ENDT_NO] end,
  [IUWP4_COVG_CD] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP4_COVG_CD] end,
  [IUWP4_COVG_SEQ] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP4_COVG_SEQ] end,
  [IUWP4_OTHER_COVG_CD] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP4_OTHER_COVG_CD] end,
  [IUWP4_TAX_TYPE] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP4_TAX_TYPE] end   where [IUWP4_POL_NO] = @pkc1
  and [IUWP4_POL_ENDT_NO] = @pkc2
  and [IUWP4_COVG_CD] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP4_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_COVG_CD] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL4P_SG]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMPL4P_SG] set
  [IUWP4_COVG_SEQ] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP4_COVG_SEQ] end,
  [IUWP4_OTHER_COVG_CD] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP4_OTHER_COVG_CD] end,
  [IUWP4_TAX_TYPE] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP4_TAX_TYPE] end   where [IUWP4_POL_NO] = @pkc1
  and [IUWP4_POL_ENDT_NO] = @pkc2
  and [IUWP4_COVG_CD] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP4_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_COVG_CD] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL4P_SG]', @param2=@primarykey_text   End
end 
end 

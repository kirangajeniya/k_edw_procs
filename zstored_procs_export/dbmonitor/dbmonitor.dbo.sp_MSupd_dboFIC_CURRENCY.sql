-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboFIC_CURRENCY

create procedure [sp_MSupd_dboFIC_CURRENCY]
  @c1 varchar(4) = NULL,
  @c2 varchar(4) = NULL,
  @c3 varchar(30) = NULL,
  @c4 varchar(1) = NULL,
  @c5 numeric(2,0) = NULL,
  @c6 numeric(1,0) = NULL,
  @c7 numeric(20,0) = NULL,
  @c8 varchar(30) = NULL,
  @c9 varchar(30) = NULL,
  @c10 varchar(30) = NULL,
  @c11 varchar(30) = NULL,
  @c12 numeric(6,0) = NULL,
  @c13 numeric(6,0) = NULL,
  @c14 varchar(5) = NULL,
  @c15 varchar(2000) = NULL,
  @c16 varchar(2000) = NULL,
  @c17 varchar(10) = NULL,
  @pkc1 varchar(4) = NULL,
  @bitmap binary(3)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[FIC_CURRENCY] set
  [CR_CD] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [CR_CD] end,
  [CR_CD_ISO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [CR_CD_ISO] end,
  [CR_CD_DC] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [CR_CD_DC] end,
  [CR_CD_TP] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [CR_CD_TP] end,
  [CR_PRECISION] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CR_PRECISION] end,
  [CR_ROUND_RULE] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [CR_ROUND_RULE] end,
  [CR_SCALE] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [CR_SCALE] end,
  [CR_UNIT_MAJOR] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [CR_UNIT_MAJOR] end,
  [CR_UNIT_MINOR] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [CR_UNIT_MINOR] end,
  [CR_DIS_FORMAT] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [CR_DIS_FORMAT] end,
  [CR_ENT_ID] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [CR_ENT_ID] end,
  [CR_ENT_DT] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [CR_ENT_DT] end,
  [CR_ENT_TM] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [CR_ENT_TM] end,
  [HASALLOW] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [PROD_LIST] end,
  [CR_WORD_DISP_FORMAT] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [CR_WORD_DISP_FORMAT] end   where [CR_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CR_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FIC_CURRENCY]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[FIC_CURRENCY] set
  [CR_CD_ISO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [CR_CD_ISO] end,
  [CR_CD_DC] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [CR_CD_DC] end,
  [CR_CD_TP] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [CR_CD_TP] end,
  [CR_PRECISION] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CR_PRECISION] end,
  [CR_ROUND_RULE] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [CR_ROUND_RULE] end,
  [CR_SCALE] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [CR_SCALE] end,
  [CR_UNIT_MAJOR] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [CR_UNIT_MAJOR] end,
  [CR_UNIT_MINOR] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [CR_UNIT_MINOR] end,
  [CR_DIS_FORMAT] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [CR_DIS_FORMAT] end,
  [CR_ENT_ID] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [CR_ENT_ID] end,
  [CR_ENT_DT] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [CR_ENT_DT] end,
  [CR_ENT_TM] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [CR_ENT_TM] end,
  [HASALLOW] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [PROD_LIST] end,
  [CR_WORD_DISP_FORMAT] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [CR_WORD_DISP_FORMAT] end   where [CR_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CR_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FIC_CURRENCY]', @param2=@primarykey_text   End
end 
end 

-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboFICC_S_CLAIMITEM

create procedure [sp_MSupd_dboFICC_S_CLAIMITEM]
  @c1 varchar(16) = NULL,
  @c2 varchar(70) = NULL,
  @c3 varchar(70) = NULL,
  @c4 varchar(70) = NULL,
  @c5 varchar(70) = NULL,
  @c6 varchar(4) = NULL,
  @c7 varchar(16) = NULL,
  @c8 varchar(40) = NULL,
  @c9 numeric(21,6) = NULL,
  @c10 varchar(30) = NULL,
  @c11 varchar(12) = NULL,
  @c12 numeric(3,0) = NULL,
  @c13 numeric(21,6) = NULL,
  @c14 varchar(5) = NULL,
  @c15 varchar(2) = NULL,
  @c16 varchar(2) = NULL,
  @c17 varchar(15) = NULL,
  @c18 varchar(3) = NULL,
  @c19 varchar(4) = NULL,
  @c20 varchar(4) = NULL,
  @c21 varchar(4) = NULL,
  @c22 varchar(4) = NULL,
  @c23 varchar(12) = NULL,
  @c24 varchar(4) = NULL,
  @c25 varchar(4) = NULL,
  @c26 varchar(4) = NULL,
  @c27 varchar(4) = NULL,
  @c28 varchar(4) = NULL,
  @c29 varchar(8) = NULL,
  @c30 float = NULL,
  @c31 varchar(12) = NULL,
  @c32 varchar(4) = NULL,
  @c33 varchar(30) = NULL,
  @c34 varchar(30) = NULL,
  @c35 varchar(3) = NULL,
  @c36 varchar(30) = NULL,
  @c37 varchar(30) = NULL,
  @c38 varchar(30) = NULL,
  @c39 varchar(4) = NULL,
  @c40 varchar(2) = NULL,
  @c41 varchar(20) = NULL,
  @c42 numeric(21,6) = NULL,
  @c43 varchar(255) = NULL,
  @c44 varchar(70) = NULL,
  @c45 varchar(3) = NULL,
  @c46 numeric(21,6) = NULL,
  @pkc1 varchar(16) = NULL,
  @bitmap binary(6)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[FICC_S_CLAIMITEM] set
  [CLAIMNO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [CLAIMNO] end,
  [LINE1] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [LINE1] end,
  [LINE2] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [LINE2] end,
  [LINE3] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [LINE3] end,
  [LINE4] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [LINE4] end,
  [RISKCATEGORY] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [RISKCATEGORY] end,
  [BLOCK] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [BLOCK] end,
  [BENEFICIARY] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [BENEFICIARY] end,
  [SIVALUE] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [SIVALUE] end,
  [WARRANTY] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [WARRANTY] end,
  [OTHERPARTY] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [OTHERPARTY] end,
  [AGELIMIT] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [AGELIMIT] end,
  [DEDUCTIBLE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [DEDUCTIBLE] end,
  [ITEMNO] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [ITEMNO] end,
  [SECTIONNO] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [SECTIONNO] end,
  [RBG] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [RBG] end,
  [IC_NO] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IC_NO] end,
  [SUBJ_SEQ_NO] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [SUBJ_SEQ_NO] end,
  [DISEASE_CD] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [DISEASE_CD] end,
  [PA_JOB] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [PA_JOB] end,
  [PA_TRADE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [PA_TRADE] end,
  [PA_OCCUP_CL] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [PA_OCCUP_CL] end,
  [PA_CD] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [PA_CD] end,
  [MA_SHIP_CL] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [MA_SHIP_CL] end,
  [MA_PACK_CD] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [MA_PACK_CD] end,
  [MA_VOY_TP] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [MA_VOY_TP] end,
  [WC_TRADE_CD] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [WC_TRADE_CD] end,
  [FR_BLD] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [FR_BLD] end,
  [FR_OCCUP_CD] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [FR_OCCUP_CD] end,
  [MR_DRV_AGE] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [MR_DRV_AGE] end,
  [MR_DRV_CD] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [MR_DRV_CD] end,
  [MR_YR_MFR] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [MR_YR_MFR] end,
  [MR_MODEL] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [MR_MODEL] end,
  [MR_MAKE] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [MR_MAKE] end,
  [PA_AGE] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [PA_AGE] end,
  [VEHICLENO] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [VEHICLENO] end,
  [ENGINENO] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [ENGINENO] end,
  [CHASSISNO] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [CHASSISNO] end,
  [JOB_CATEGORY] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [JOB_CATEGORY] end,
  [MR_DRV_NO] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [MR_DRV_NO] end,
  [DEDUCTIBLE_CD] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [DEDUCTIBLE_CD] end,
  [SIBASEVALUE] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [SIBASEVALUE] end,
  [DEDUCTIBLE_DESC] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [DEDUCTIBLE_DESC] end,
  [LINE5] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [LINE5] end,
  [ENDTNO] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [ENDTNO] end,
  [EML] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [EML] end   where [CLAIMNO] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_CLAIMITEM]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[FICC_S_CLAIMITEM] set
  [LINE1] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [LINE1] end,
  [LINE2] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [LINE2] end,
  [LINE3] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [LINE3] end,
  [LINE4] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [LINE4] end,
  [RISKCATEGORY] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [RISKCATEGORY] end,
  [BLOCK] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [BLOCK] end,
  [BENEFICIARY] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [BENEFICIARY] end,
  [SIVALUE] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [SIVALUE] end,
  [WARRANTY] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [WARRANTY] end,
  [OTHERPARTY] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [OTHERPARTY] end,
  [AGELIMIT] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [AGELIMIT] end,
  [DEDUCTIBLE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [DEDUCTIBLE] end,
  [ITEMNO] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [ITEMNO] end,
  [SECTIONNO] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [SECTIONNO] end,
  [RBG] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [RBG] end,
  [IC_NO] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IC_NO] end,
  [SUBJ_SEQ_NO] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [SUBJ_SEQ_NO] end,
  [DISEASE_CD] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [DISEASE_CD] end,
  [PA_JOB] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [PA_JOB] end,
  [PA_TRADE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [PA_TRADE] end,
  [PA_OCCUP_CL] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [PA_OCCUP_CL] end,
  [PA_CD] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [PA_CD] end,
  [MA_SHIP_CL] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [MA_SHIP_CL] end,
  [MA_PACK_CD] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [MA_PACK_CD] end,
  [MA_VOY_TP] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [MA_VOY_TP] end,
  [WC_TRADE_CD] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [WC_TRADE_CD] end,
  [FR_BLD] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [FR_BLD] end,
  [FR_OCCUP_CD] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [FR_OCCUP_CD] end,
  [MR_DRV_AGE] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [MR_DRV_AGE] end,
  [MR_DRV_CD] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [MR_DRV_CD] end,
  [MR_YR_MFR] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [MR_YR_MFR] end,
  [MR_MODEL] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [MR_MODEL] end,
  [MR_MAKE] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [MR_MAKE] end,
  [PA_AGE] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [PA_AGE] end,
  [VEHICLENO] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [VEHICLENO] end,
  [ENGINENO] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [ENGINENO] end,
  [CHASSISNO] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [CHASSISNO] end,
  [JOB_CATEGORY] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [JOB_CATEGORY] end,
  [MR_DRV_NO] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [MR_DRV_NO] end,
  [DEDUCTIBLE_CD] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [DEDUCTIBLE_CD] end,
  [SIBASEVALUE] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [SIBASEVALUE] end,
  [DEDUCTIBLE_DESC] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [DEDUCTIBLE_DESC] end,
  [LINE5] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [LINE5] end,
  [ENDTNO] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [ENDTNO] end,
  [EML] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [EML] end   where [CLAIMNO] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_CLAIMITEM]', @param2=@primarykey_text   End
end 
end 

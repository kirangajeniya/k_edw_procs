-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboFICC_S_CAMMT

create procedure [sp_MSupd_dboFICC_S_CAMMT]
  @c1 varchar(16) = NULL,
  @c2 numeric(21,6) = NULL,
  @c3 numeric(21,6) = NULL,
  @c4 numeric(21,6) = NULL,
  @c5 numeric(21,6) = NULL,
  @c6 numeric(21,6) = NULL,
  @c7 numeric(21,6) = NULL,
  @c8 numeric(21,6) = NULL,
  @c9 numeric(21,6) = NULL,
  @c10 numeric(21,6) = NULL,
  @c11 numeric(21,6) = NULL,
  @c12 numeric(21,6) = NULL,
  @c13 numeric(21,6) = NULL,
  @c14 numeric(21,6) = NULL,
  @c15 numeric(21,6) = NULL,
  @c16 numeric(21,6) = NULL,
  @c17 numeric(21,6) = NULL,
  @c18 numeric(21,6) = NULL,
  @c19 numeric(21,6) = NULL,
  @c20 numeric(21,6) = NULL,
  @c21 numeric(21,6) = NULL,
  @c22 numeric(21,6) = NULL,
  @c23 numeric(21,6) = NULL,
  @c24 numeric(21,6) = NULL,
  @c25 numeric(21,6) = NULL,
  @c26 numeric(21,6) = NULL,
  @c27 numeric(21,6) = NULL,
  @c28 numeric(21,6) = NULL,
  @c29 numeric(21,6) = NULL,
  @c30 numeric(21,6) = NULL,
  @c31 numeric(21,6) = NULL,
  @c32 numeric(21,6) = NULL,
  @c33 numeric(21,6) = NULL,
  @c34 numeric(21,6) = NULL,
  @c35 numeric(21,6) = NULL,
  @c36 numeric(21,6) = NULL,
  @c37 numeric(21,6) = NULL,
  @c38 numeric(21,6) = NULL,
  @c39 numeric(21,6) = NULL,
  @c40 numeric(21,6) = NULL,
  @c41 numeric(21,6) = NULL,
  @c42 numeric(21,6) = NULL,
  @c43 numeric(21,6) = NULL,
  @c44 numeric(21,6) = NULL,
  @c45 numeric(21,6) = NULL,
  @c46 numeric(21,6) = NULL,
  @c47 numeric(21,6) = NULL,
  @c48 numeric(21,6) = NULL,
  @c49 numeric(21,6) = NULL,
  @c50 numeric(21,6) = NULL,
  @c51 numeric(21,6) = NULL,
  @c52 numeric(21,6) = NULL,
  @c53 numeric(21,6) = NULL,
  @c54 numeric(21,6) = NULL,
  @c55 numeric(21,6) = NULL,
  @c56 numeric(21,6) = NULL,
  @c57 numeric(21,6) = NULL,
  @c58 numeric(21,6) = NULL,
  @c59 numeric(21,6) = NULL,
  @c60 numeric(21,6) = NULL,
  @c61 numeric(21,6) = NULL,
  @c62 numeric(21,6) = NULL,
  @c63 numeric(21,6) = NULL,
  @c64 numeric(21,6) = NULL,
  @c65 numeric(21,6) = NULL,
  @c66 numeric(21,6) = NULL,
  @c67 numeric(21,6) = NULL,
  @c68 numeric(21,6) = NULL,
  @c69 numeric(21,6) = NULL,
  @c70 numeric(21,6) = NULL,
  @c71 numeric(21,6) = NULL,
  @c72 numeric(21,6) = NULL,
  @c73 numeric(21,6) = NULL,
  @c74 numeric(21,6) = NULL,
  @c75 numeric(21,6) = NULL,
  @c76 numeric(21,6) = NULL,
  @c77 numeric(21,6) = NULL,
  @c78 numeric(21,6) = NULL,
  @c79 numeric(21,6) = NULL,
  @c80 numeric(21,6) = NULL,
  @c81 numeric(21,6) = NULL,
  @c82 numeric(21,6) = NULL,
  @c83 numeric(21,6) = NULL,
  @c84 numeric(21,6) = NULL,
  @c85 numeric(21,6) = NULL,
  @c86 numeric(21,6) = NULL,
  @c87 numeric(21,6) = NULL,
  @c88 numeric(21,6) = NULL,
  @c89 numeric(21,6) = NULL,
  @c90 numeric(21,6) = NULL,
  @c91 numeric(21,6) = NULL,
  @c92 numeric(21,6) = NULL,
  @c93 numeric(21,6) = NULL,
  @c94 numeric(21,6) = NULL,
  @c95 numeric(21,6) = NULL,
  @c96 numeric(21,6) = NULL,
  @c97 numeric(21,6) = NULL,
  @c98 numeric(21,6) = NULL,
  @c99 numeric(21,6) = NULL,
  @c100 numeric(21,6) = NULL,
  @c101 numeric(21,6) = NULL,
  @c102 numeric(21,6) = NULL,
  @c103 numeric(21,6) = NULL,
  @c104 numeric(21,6) = NULL,
  @c105 numeric(21,6) = NULL,
  @c106 numeric(21,6) = NULL,
  @c107 numeric(21,6) = NULL,
  @c108 numeric(21,6) = NULL,
  @c109 numeric(21,6) = NULL,
  @c110 numeric(21,6) = NULL,
  @c111 numeric(21,6) = NULL,
  @c112 numeric(21,6) = NULL,
  @pkc1 varchar(16) = NULL,
  @bitmap binary(14)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[FICC_S_CAMMT] set
  [CLAIMNO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [CLAIMNO] end,
  [OS_LOSS_ORG] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [OS_LOSS_ORG] end,
  [OS_EXPENSE_ORG] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [OS_EXPENSE_ORG] end,
  [OS_WITHOLD_ORG] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [OS_WITHOLD_ORG] end,
  [OS_TAX_ORG] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [OS_TAX_ORG] end,
  [OS_CHARGES_ORG] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [OS_CHARGES_ORG] end,
  [OS_XOL_ORG] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [OS_XOL_ORG] end,
  [OS_LOSS_BASE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [OS_LOSS_BASE] end,
  [OS_EXPENSE_BASE] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [OS_EXPENSE_BASE] end,
  [OS_WITHOLD_BASE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [OS_WITHOLD_BASE] end,
  [OS_TAX_BASE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [OS_TAX_BASE] end,
  [OS_CHARGES_BASE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [OS_CHARGES_BASE] end,
  [OS_XOL_BASE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [OS_XOL_BASE] end,
  [OS_LOSS_PRM] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [OS_LOSS_PRM] end,
  [OS_EXPENSE_PRM] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [OS_EXPENSE_PRM] end,
  [OS_WITHOLD_PRM] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [OS_WITHOLD_PRM] end,
  [OS_TAX_PRM] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [OS_TAX_PRM] end,
  [OS_CHARGES_PRM] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [OS_CHARGES_PRM] end,
  [OS_XOL_PRM] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [OS_XOL_PRM] end,
  [OUR_OS_LOSS_ORG] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [OUR_OS_LOSS_ORG] end,
  [OUR_OS_EXPENSE_ORG] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [OUR_OS_EXPENSE_ORG] end,
  [OUR_OS_WITHOLD_ORG] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [OUR_OS_WITHOLD_ORG] end,
  [OUR_OS_TAX_ORG] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [OUR_OS_TAX_ORG] end,
  [OUR_OS_CHARGES_ORG] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [OUR_OS_CHARGES_ORG] end,
  [OUR_OS_XOL_ORG] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [OUR_OS_XOL_ORG] end,
  [OUR_OS_LOSS_BASE] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [OUR_OS_LOSS_BASE] end,
  [OUR_OS_EXPENSE_BASE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [OUR_OS_EXPENSE_BASE] end,
  [OUR_OS_WITHOLD_BASE] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [OUR_OS_WITHOLD_BASE] end,
  [OUR_OS_TAX_BASE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [OUR_OS_TAX_BASE] end,
  [OUR_OS_CHARGES_BASE] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [OUR_OS_CHARGES_BASE] end,
  [OUR_OS_XOL_BASE] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [OUR_OS_XOL_BASE] end,
  [OUR_OS_LOSS_PRM] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [OUR_OS_LOSS_PRM] end,
  [OUR_OS_EXPENSE_PRM] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [OUR_OS_EXPENSE_PRM] end,
  [OUR_OS_WITHOLD_PRM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [OUR_OS_WITHOLD_PRM] end,
  [OUR_OS_TAX_PRM] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [OUR_OS_TAX_PRM] end,
  [OUR_OS_CHARGES_PRM] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [OUR_OS_CHARGES_PRM] end,
  [OUR_OS_XOL_PRM] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [OUR_OS_XOL_PRM] end,
  [PD_LOSS_ORG] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [PD_LOSS_ORG] end,
  [PD_EXPENSE_ORG] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [PD_EXPENSE_ORG] end,
  [PD_WITHOLD_ORG] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [PD_WITHOLD_ORG] end,
  [PD_TAX_ORG] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [PD_TAX_ORG] end,
  [PD_CHARGES_ORG] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [PD_CHARGES_ORG] end,
  [PD_XOL_ORG] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [PD_XOL_ORG] end,
  [PD_LOSS_BASE] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [PD_LOSS_BASE] end,
  [PD_EXPENSE_BASE] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [PD_EXPENSE_BASE] end,
  [PD_WITHOLD_BASE] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [PD_WITHOLD_BASE] end,
  [PD_TAX_BASE] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [PD_TAX_BASE] end,
  [PD_CHARGES_BASE] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [PD_CHARGES_BASE] end,
  [PD_XOL_BASE] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [PD_XOL_BASE] end,
  [PD_LOSS_PRM] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [PD_LOSS_PRM] end,
  [PD_EXPENSE_PRM] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [PD_EXPENSE_PRM] end,
  [PD_WITHOLD_PRM] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [PD_WITHOLD_PRM] end,
  [PD_TAX_PRM] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [PD_TAX_PRM] end,
  [PD_CHARGES_PRM] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [PD_CHARGES_PRM] end,
  [PD_XOL_PRM] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [PD_XOL_PRM] end,
  [OUR_PD_LOSS_ORG] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [OUR_PD_LOSS_ORG] end,
  [OUR_PD_EXPENSE_ORG] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [OUR_PD_EXPENSE_ORG] end,
  [OUR_PD_WITHOLD_ORG] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [OUR_PD_WITHOLD_ORG] end,
  [OUR_PD_TAX_ORG] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [OUR_PD_TAX_ORG] end,
  [OUR_PD_CHARGES_ORG] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [OUR_PD_CHARGES_ORG] end,
  [OUR_PD_XOL_ORG] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [OUR_PD_XOL_ORG] end,
  [OUR_PD_LOSS_BASE] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [OUR_PD_LOSS_BASE] end,
  [OUR_PD_EXPENSE_BASE] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [OUR_PD_EXPENSE_BASE] end,
  [OUR_PD_WITHOLD_BASE] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [OUR_PD_WITHOLD_BASE] end,
  [OUR_PD_TAX_BASE] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [OUR_PD_TAX_BASE] end,
  [OUR_PD_CHARGES_BASE] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [OUR_PD_CHARGES_BASE] end,
  [OUR_PD_XOL_BASE] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [OUR_PD_XOL_BASE] end,
  [OUR_PD_LOSS_PRM] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [OUR_PD_LOSS_PRM] end,
  [OUR_PD_EXPENSE_PRM] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [OUR_PD_EXPENSE_PRM] end,
  [OUR_PD_WITHOLD_PRM] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [OUR_PD_WITHOLD_PRM] end,
  [OUR_PD_TAX_PRM] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [OUR_PD_TAX_PRM] end,
  [OUR_PD_CHARGES_PRM] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [OUR_PD_CHARGES_PRM] end,
  [OUR_PD_XOL_PRM] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [OUR_PD_XOL_PRM] end,
  [RI_OS_LOSS_ORG] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [RI_OS_LOSS_ORG] end,
  [RI_OS_EXPENSE_ORG] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [RI_OS_EXPENSE_ORG] end,
  [RI_OS_WITHOLD_ORG] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [RI_OS_WITHOLD_ORG] end,
  [RI_OS_TAX_ORG] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [RI_OS_TAX_ORG] end,
  [RI_OS_CHARGES_ORG] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [RI_OS_CHARGES_ORG] end,
  [RI_OS_XOL_ORG] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [RI_OS_XOL_ORG] end,
  [RI_OS_LOSS_BASE] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [RI_OS_LOSS_BASE] end,
  [RI_OS_EXPENSE_BASE] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [RI_OS_EXPENSE_BASE] end,
  [RI_OS_WITHOLD_BASE] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [RI_OS_WITHOLD_BASE] end,
  [RI_OS_TAX_BASE] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [RI_OS_TAX_BASE] end,
  [RI_OS_CHARGES_BASE] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [RI_OS_CHARGES_BASE] end,
  [RI_OS_XOL_BASE] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [RI_OS_XOL_BASE] end,
  [RI_OS_LOSS_PRM] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [RI_OS_LOSS_PRM] end,
  [RI_OS_EXPENSE_PRM] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [RI_OS_EXPENSE_PRM] end,
  [RI_OS_WITHOLD_PRM] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [RI_OS_WITHOLD_PRM] end,
  [RI_OS_TAX_PRM] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [RI_OS_TAX_PRM] end,
  [RI_OS_CHARGES_PRM] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [RI_OS_CHARGES_PRM] end,
  [RI_OS_XOL_PRM] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [RI_OS_XOL_PRM] end,
  [RI_PD_LOSS_ORG] = case substring(@bitmap,12,1) & 8 when 8 then @c92 else [RI_PD_LOSS_ORG] end,
  [RI_PD_EXPENSE_ORG] = case substring(@bitmap,12,1) & 16 when 16 then @c93 else [RI_PD_EXPENSE_ORG] end,
  [RI_PD_WITHOLD_ORG] = case substring(@bitmap,12,1) & 32 when 32 then @c94 else [RI_PD_WITHOLD_ORG] end,
  [RI_PD_TAX_ORG] = case substring(@bitmap,12,1) & 64 when 64 then @c95 else [RI_PD_TAX_ORG] end,
  [RI_PD_CHARGES_ORG] = case substring(@bitmap,12,1) & 128 when 128 then @c96 else [RI_PD_CHARGES_ORG] end,
  [RI_PD_XOL_ORG] = case substring(@bitmap,13,1) & 1 when 1 then @c97 else [RI_PD_XOL_ORG] end,
  [RI_PD_LOSS_BASE] = case substring(@bitmap,13,1) & 2 when 2 then @c98 else [RI_PD_LOSS_BASE] end,
  [RI_PD_EXPENSE_BASE] = case substring(@bitmap,13,1) & 4 when 4 then @c99 else [RI_PD_EXPENSE_BASE] end,
  [RI_PD_WITHOLD_BASE] = case substring(@bitmap,13,1) & 8 when 8 then @c100 else [RI_PD_WITHOLD_BASE] end,
  [RI_PD_TAX_BASE] = case substring(@bitmap,13,1) & 16 when 16 then @c101 else [RI_PD_TAX_BASE] end,
  [RI_PD_CHARGES_BASE] = case substring(@bitmap,13,1) & 32 when 32 then @c102 else [RI_PD_CHARGES_BASE] end,
  [RI_PD_XOL_BASE] = case substring(@bitmap,13,1) & 64 when 64 then @c103 else [RI_PD_XOL_BASE] end,
  [RI_PD_LOSS_PRM] = case substring(@bitmap,13,1) & 128 when 128 then @c104 else [RI_PD_LOSS_PRM] end,
  [RI_PD_EXPENSE_PRM] = case substring(@bitmap,14,1) & 1 when 1 then @c105 else [RI_PD_EXPENSE_PRM] end,
  [RI_PD_WITHOLD_PRM] = case substring(@bitmap,14,1) & 2 when 2 then @c106 else [RI_PD_WITHOLD_PRM] end,
  [RI_PD_TAX_PRM] = case substring(@bitmap,14,1) & 4 when 4 then @c107 else [RI_PD_TAX_PRM] end,
  [RI_PD_CHARGES_PRM] = case substring(@bitmap,14,1) & 8 when 8 then @c108 else [RI_PD_CHARGES_PRM] end,
  [RI_PD_XOL_PRM] = case substring(@bitmap,14,1) & 16 when 16 then @c109 else [RI_PD_XOL_PRM] end,
  [TOT_SALV_EST] = case substring(@bitmap,14,1) & 32 when 32 then @c110 else [TOT_SALV_EST] end,
  [TOT_XOL_OS] = case substring(@bitmap,14,1) & 64 when 64 then @c111 else [TOT_XOL_OS] end,
  [TOT_XOL_PD] = case substring(@bitmap,14,1) & 128 when 128 then @c112 else [TOT_XOL_PD] end   where [CLAIMNO] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_CAMMT]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[FICC_S_CAMMT] set
  [OS_LOSS_ORG] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [OS_LOSS_ORG] end,
  [OS_EXPENSE_ORG] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [OS_EXPENSE_ORG] end,
  [OS_WITHOLD_ORG] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [OS_WITHOLD_ORG] end,
  [OS_TAX_ORG] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [OS_TAX_ORG] end,
  [OS_CHARGES_ORG] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [OS_CHARGES_ORG] end,
  [OS_XOL_ORG] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [OS_XOL_ORG] end,
  [OS_LOSS_BASE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [OS_LOSS_BASE] end,
  [OS_EXPENSE_BASE] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [OS_EXPENSE_BASE] end,
  [OS_WITHOLD_BASE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [OS_WITHOLD_BASE] end,
  [OS_TAX_BASE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [OS_TAX_BASE] end,
  [OS_CHARGES_BASE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [OS_CHARGES_BASE] end,
  [OS_XOL_BASE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [OS_XOL_BASE] end,
  [OS_LOSS_PRM] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [OS_LOSS_PRM] end,
  [OS_EXPENSE_PRM] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [OS_EXPENSE_PRM] end,
  [OS_WITHOLD_PRM] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [OS_WITHOLD_PRM] end,
  [OS_TAX_PRM] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [OS_TAX_PRM] end,
  [OS_CHARGES_PRM] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [OS_CHARGES_PRM] end,
  [OS_XOL_PRM] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [OS_XOL_PRM] end,
  [OUR_OS_LOSS_ORG] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [OUR_OS_LOSS_ORG] end,
  [OUR_OS_EXPENSE_ORG] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [OUR_OS_EXPENSE_ORG] end,
  [OUR_OS_WITHOLD_ORG] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [OUR_OS_WITHOLD_ORG] end,
  [OUR_OS_TAX_ORG] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [OUR_OS_TAX_ORG] end,
  [OUR_OS_CHARGES_ORG] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [OUR_OS_CHARGES_ORG] end,
  [OUR_OS_XOL_ORG] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [OUR_OS_XOL_ORG] end,
  [OUR_OS_LOSS_BASE] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [OUR_OS_LOSS_BASE] end,
  [OUR_OS_EXPENSE_BASE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [OUR_OS_EXPENSE_BASE] end,
  [OUR_OS_WITHOLD_BASE] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [OUR_OS_WITHOLD_BASE] end,
  [OUR_OS_TAX_BASE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [OUR_OS_TAX_BASE] end,
  [OUR_OS_CHARGES_BASE] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [OUR_OS_CHARGES_BASE] end,
  [OUR_OS_XOL_BASE] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [OUR_OS_XOL_BASE] end,
  [OUR_OS_LOSS_PRM] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [OUR_OS_LOSS_PRM] end,
  [OUR_OS_EXPENSE_PRM] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [OUR_OS_EXPENSE_PRM] end,
  [OUR_OS_WITHOLD_PRM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [OUR_OS_WITHOLD_PRM] end,
  [OUR_OS_TAX_PRM] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [OUR_OS_TAX_PRM] end,
  [OUR_OS_CHARGES_PRM] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [OUR_OS_CHARGES_PRM] end,
  [OUR_OS_XOL_PRM] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [OUR_OS_XOL_PRM] end,
  [PD_LOSS_ORG] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [PD_LOSS_ORG] end,
  [PD_EXPENSE_ORG] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [PD_EXPENSE_ORG] end,
  [PD_WITHOLD_ORG] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [PD_WITHOLD_ORG] end,
  [PD_TAX_ORG] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [PD_TAX_ORG] end,
  [PD_CHARGES_ORG] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [PD_CHARGES_ORG] end,
  [PD_XOL_ORG] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [PD_XOL_ORG] end,
  [PD_LOSS_BASE] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [PD_LOSS_BASE] end,
  [PD_EXPENSE_BASE] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [PD_EXPENSE_BASE] end,
  [PD_WITHOLD_BASE] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [PD_WITHOLD_BASE] end,
  [PD_TAX_BASE] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [PD_TAX_BASE] end,
  [PD_CHARGES_BASE] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [PD_CHARGES_BASE] end,
  [PD_XOL_BASE] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [PD_XOL_BASE] end,
  [PD_LOSS_PRM] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [PD_LOSS_PRM] end,
  [PD_EXPENSE_PRM] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [PD_EXPENSE_PRM] end,
  [PD_WITHOLD_PRM] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [PD_WITHOLD_PRM] end,
  [PD_TAX_PRM] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [PD_TAX_PRM] end,
  [PD_CHARGES_PRM] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [PD_CHARGES_PRM] end,
  [PD_XOL_PRM] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [PD_XOL_PRM] end,
  [OUR_PD_LOSS_ORG] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [OUR_PD_LOSS_ORG] end,
  [OUR_PD_EXPENSE_ORG] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [OUR_PD_EXPENSE_ORG] end,
  [OUR_PD_WITHOLD_ORG] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [OUR_PD_WITHOLD_ORG] end,
  [OUR_PD_TAX_ORG] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [OUR_PD_TAX_ORG] end,
  [OUR_PD_CHARGES_ORG] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [OUR_PD_CHARGES_ORG] end,
  [OUR_PD_XOL_ORG] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [OUR_PD_XOL_ORG] end,
  [OUR_PD_LOSS_BASE] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [OUR_PD_LOSS_BASE] end,
  [OUR_PD_EXPENSE_BASE] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [OUR_PD_EXPENSE_BASE] end,
  [OUR_PD_WITHOLD_BASE] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [OUR_PD_WITHOLD_BASE] end,
  [OUR_PD_TAX_BASE] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [OUR_PD_TAX_BASE] end,
  [OUR_PD_CHARGES_BASE] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [OUR_PD_CHARGES_BASE] end,
  [OUR_PD_XOL_BASE] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [OUR_PD_XOL_BASE] end,
  [OUR_PD_LOSS_PRM] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [OUR_PD_LOSS_PRM] end,
  [OUR_PD_EXPENSE_PRM] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [OUR_PD_EXPENSE_PRM] end,
  [OUR_PD_WITHOLD_PRM] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [OUR_PD_WITHOLD_PRM] end,
  [OUR_PD_TAX_PRM] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [OUR_PD_TAX_PRM] end,
  [OUR_PD_CHARGES_PRM] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [OUR_PD_CHARGES_PRM] end,
  [OUR_PD_XOL_PRM] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [OUR_PD_XOL_PRM] end,
  [RI_OS_LOSS_ORG] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [RI_OS_LOSS_ORG] end,
  [RI_OS_EXPENSE_ORG] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [RI_OS_EXPENSE_ORG] end,
  [RI_OS_WITHOLD_ORG] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [RI_OS_WITHOLD_ORG] end,
  [RI_OS_TAX_ORG] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [RI_OS_TAX_ORG] end,
  [RI_OS_CHARGES_ORG] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [RI_OS_CHARGES_ORG] end,
  [RI_OS_XOL_ORG] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [RI_OS_XOL_ORG] end,
  [RI_OS_LOSS_BASE] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [RI_OS_LOSS_BASE] end,
  [RI_OS_EXPENSE_BASE] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [RI_OS_EXPENSE_BASE] end,
  [RI_OS_WITHOLD_BASE] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [RI_OS_WITHOLD_BASE] end,
  [RI_OS_TAX_BASE] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [RI_OS_TAX_BASE] end,
  [RI_OS_CHARGES_BASE] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [RI_OS_CHARGES_BASE] end,
  [RI_OS_XOL_BASE] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [RI_OS_XOL_BASE] end,
  [RI_OS_LOSS_PRM] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [RI_OS_LOSS_PRM] end,
  [RI_OS_EXPENSE_PRM] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [RI_OS_EXPENSE_PRM] end,
  [RI_OS_WITHOLD_PRM] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [RI_OS_WITHOLD_PRM] end,
  [RI_OS_TAX_PRM] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [RI_OS_TAX_PRM] end,
  [RI_OS_CHARGES_PRM] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [RI_OS_CHARGES_PRM] end,
  [RI_OS_XOL_PRM] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [RI_OS_XOL_PRM] end,
  [RI_PD_LOSS_ORG] = case substring(@bitmap,12,1) & 8 when 8 then @c92 else [RI_PD_LOSS_ORG] end,
  [RI_PD_EXPENSE_ORG] = case substring(@bitmap,12,1) & 16 when 16 then @c93 else [RI_PD_EXPENSE_ORG] end,
  [RI_PD_WITHOLD_ORG] = case substring(@bitmap,12,1) & 32 when 32 then @c94 else [RI_PD_WITHOLD_ORG] end,
  [RI_PD_TAX_ORG] = case substring(@bitmap,12,1) & 64 when 64 then @c95 else [RI_PD_TAX_ORG] end,
  [RI_PD_CHARGES_ORG] = case substring(@bitmap,12,1) & 128 when 128 then @c96 else [RI_PD_CHARGES_ORG] end,
  [RI_PD_XOL_ORG] = case substring(@bitmap,13,1) & 1 when 1 then @c97 else [RI_PD_XOL_ORG] end,
  [RI_PD_LOSS_BASE] = case substring(@bitmap,13,1) & 2 when 2 then @c98 else [RI_PD_LOSS_BASE] end,
  [RI_PD_EXPENSE_BASE] = case substring(@bitmap,13,1) & 4 when 4 then @c99 else [RI_PD_EXPENSE_BASE] end,
  [RI_PD_WITHOLD_BASE] = case substring(@bitmap,13,1) & 8 when 8 then @c100 else [RI_PD_WITHOLD_BASE] end,
  [RI_PD_TAX_BASE] = case substring(@bitmap,13,1) & 16 when 16 then @c101 else [RI_PD_TAX_BASE] end,
  [RI_PD_CHARGES_BASE] = case substring(@bitmap,13,1) & 32 when 32 then @c102 else [RI_PD_CHARGES_BASE] end,
  [RI_PD_XOL_BASE] = case substring(@bitmap,13,1) & 64 when 64 then @c103 else [RI_PD_XOL_BASE] end,
  [RI_PD_LOSS_PRM] = case substring(@bitmap,13,1) & 128 when 128 then @c104 else [RI_PD_LOSS_PRM] end,
  [RI_PD_EXPENSE_PRM] = case substring(@bitmap,14,1) & 1 when 1 then @c105 else [RI_PD_EXPENSE_PRM] end,
  [RI_PD_WITHOLD_PRM] = case substring(@bitmap,14,1) & 2 when 2 then @c106 else [RI_PD_WITHOLD_PRM] end,
  [RI_PD_TAX_PRM] = case substring(@bitmap,14,1) & 4 when 4 then @c107 else [RI_PD_TAX_PRM] end,
  [RI_PD_CHARGES_PRM] = case substring(@bitmap,14,1) & 8 when 8 then @c108 else [RI_PD_CHARGES_PRM] end,
  [RI_PD_XOL_PRM] = case substring(@bitmap,14,1) & 16 when 16 then @c109 else [RI_PD_XOL_PRM] end,
  [TOT_SALV_EST] = case substring(@bitmap,14,1) & 32 when 32 then @c110 else [TOT_SALV_EST] end,
  [TOT_XOL_OS] = case substring(@bitmap,14,1) & 64 when 64 then @c111 else [TOT_XOL_OS] end,
  [TOT_XOL_PD] = case substring(@bitmap,14,1) & 128 when 128 then @c112 else [TOT_XOL_PD] end   where [CLAIMNO] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_CAMMT]', @param2=@primarykey_text   End
end 
end 

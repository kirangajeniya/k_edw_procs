-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboFICC_M_CMOVT

create procedure [sp_MSupd_dboFICC_M_CMOVT]
  @c1 varchar(16) = NULL,
  @c2 varchar(4) = NULL,
  @c3 varchar(2) = NULL,
  @c4 numeric(6,0) = NULL,
  @c5 varchar(30) = NULL,
  @c6 varchar(8) = NULL,
  @c7 varchar(2) = NULL,
  @c8 numeric(6,0) = NULL,
  @c9 varchar(4) = NULL,
  @c10 varchar(4) = NULL,
  @c11 varchar(1) = NULL,
  @c12 numeric(6,0) = NULL,
  @c13 varchar(8) = NULL,
  @c14 varchar(30) = NULL,
  @c15 varchar(1000) = NULL,
  @c16 varchar(30) = NULL,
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
  @c113 numeric(21,6) = NULL,
  @c114 numeric(21,6) = NULL,
  @c115 numeric(21,6) = NULL,
  @c116 numeric(21,6) = NULL,
  @c117 numeric(21,6) = NULL,
  @c118 numeric(21,6) = NULL,
  @c119 numeric(21,6) = NULL,
  @c120 numeric(21,6) = NULL,
  @c121 numeric(21,6) = NULL,
  @c122 numeric(21,6) = NULL,
  @c123 numeric(21,6) = NULL,
  @c124 numeric(21,6) = NULL,
  @c125 numeric(21,6) = NULL,
  @c126 numeric(21,6) = NULL,
  @c127 numeric(21,6) = NULL,
  @c128 numeric(21,6) = NULL,
  @c129 numeric(21,6) = NULL,
  @c130 numeric(21,6) = NULL,
  @c131 numeric(21,6) = NULL,
  @c132 numeric(21,6) = NULL,
  @c133 numeric(21,6) = NULL,
  @c134 numeric(21,6) = NULL,
  @c135 numeric(21,6) = NULL,
  @c136 numeric(21,6) = NULL,
  @c137 numeric(21,6) = NULL,
  @c138 numeric(21,6) = NULL,
  @c139 numeric(21,6) = NULL,
  @c140 numeric(21,6) = NULL,
  @c141 numeric(21,6) = NULL,
  @c142 numeric(21,6) = NULL,
  @c143 numeric(21,6) = NULL,
  @c144 numeric(21,6) = NULL,
  @c145 numeric(21,6) = NULL,
  @c146 numeric(21,6) = NULL,
  @c147 numeric(21,6) = NULL,
  @c148 numeric(21,6) = NULL,
  @c149 numeric(21,6) = NULL,
  @c150 numeric(21,6) = NULL,
  @c151 numeric(21,6) = NULL,
  @c152 numeric(21,6) = NULL,
  @c153 numeric(21,6) = NULL,
  @c154 numeric(21,6) = NULL,
  @c155 numeric(21,6) = NULL,
  @c156 numeric(21,6) = NULL,
  @c157 numeric(21,6) = NULL,
  @c158 numeric(21,6) = NULL,
  @c159 numeric(21,6) = NULL,
  @c160 numeric(21,6) = NULL,
  @c161 numeric(21,6) = NULL,
  @c162 numeric(21,6) = NULL,
  @c163 numeric(21,6) = NULL,
  @c164 numeric(21,6) = NULL,
  @c165 numeric(21,6) = NULL,
  @c166 numeric(21,6) = NULL,
  @c167 numeric(21,6) = NULL,
  @c168 numeric(21,6) = NULL,
  @c169 numeric(21,6) = NULL,
  @c170 numeric(21,6) = NULL,
  @c171 numeric(21,6) = NULL,
  @c172 numeric(21,6) = NULL,
  @c173 numeric(21,6) = NULL,
  @c174 numeric(21,6) = NULL,
  @c175 numeric(21,6) = NULL,
  @c176 numeric(21,6) = NULL,
  @c177 numeric(21,6) = NULL,
  @c178 numeric(21,6) = NULL,
  @c179 numeric(21,6) = NULL,
  @c180 numeric(21,6) = NULL,
  @c181 varchar(8) = NULL,
  @c182 varchar(30) = NULL,
  @c183 varchar(4) = NULL,
  @c184 varchar(1) = NULL,
  @c185 varchar(1) = NULL,
  @c186 varchar(30) = NULL,
  @c187 numeric(6,0) = NULL,
  @c188 varchar(16) = NULL,
  @c189 varchar(10) = NULL,
  @c190 varchar(4) = NULL,
  @c191 numeric(14,6) = NULL,
  @c192 varchar(4) = NULL,
  @c193 numeric(14,6) = NULL,
  @c194 varchar(4) = NULL,
  @c195 varchar(2) = NULL,
  @c196 varchar(1000) = NULL,
  @c197 varchar(1) = NULL,
  @c198 varchar(1) = NULL,
  @c199 varchar(1) = NULL,
  @c200 varchar(4) = NULL,
  @c201 numeric(14,6) = NULL,
  @c202 varchar(8) = NULL,
  @c203 varchar(1) = NULL,
  @c204 numeric(21,6) = NULL,
  @c205 varchar(4) = NULL,
  @c206 numeric(14,6) = NULL,
  @c207 varchar(30) = NULL,
  @c208 varchar(2) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(4) = NULL,
  @bitmap binary(26)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[FICC_M_CMOVT] set
  [CLAIMNO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [CLAIMNO] end,
  [MVMTNO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [MVMTNO] end,
  [MVMTTYPE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [MVMTTYPE] end,
  [ENTRYDATE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [ENTRYDATE] end,
  [ENTRYOPERATOR] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [ENTRYOPERATOR] end,
  [ENTRYTIME] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [ENTRYTIME] end,
  [STATUSCD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [STATUSCD] end,
  [MOVEMENTDATE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [MOVEMENTDATE] end,
  [LASTHEADERMOVEMENT] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [LASTHEADERMOVEMENT] end,
  [REASONCD] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [REASONCD] end,
  [TREATYCLAIMEXTR] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [TREATYCLAIMEXTR] end,
  [CHANGEDATE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [CHANGEDATE] end,
  [CHANGETIME] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [CHANGETIME] end,
  [CHANGEBY] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [CHANGEBY] end,
  [REMARKS1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [REMARKS1] end,
  [RI_TEXT] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [RI_TEXT] end,
  [SALV_EST] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [SALV_EST] end,
  [XOL_EST] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [XOL_EST] end,
  [MV_OB_LOSS_ORG] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [MV_OB_LOSS_ORG] end,
  [MV_OB_EXPENSE_ORG] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [MV_OB_EXPENSE_ORG] end,
  [MV_OB_WITHOLD_ORG] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [MV_OB_WITHOLD_ORG] end,
  [MV_OB_TAX_ORG] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [MV_OB_TAX_ORG] end,
  [MV_OB_CHARGES_ORG] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [MV_OB_CHARGES_ORG] end,
  [MV_OB_XOL_ORG] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [MV_OB_XOL_ORG] end,
  [MV_OB_LOSS_BASE] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [MV_OB_LOSS_BASE] end,
  [MV_OB_EXPENSE_BASE] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [MV_OB_EXPENSE_BASE] end,
  [MV_OB_WITHOLD_BASE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [MV_OB_WITHOLD_BASE] end,
  [MV_OB_TAX_BASE] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [MV_OB_TAX_BASE] end,
  [MV_OB_CHARGES_BASE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [MV_OB_CHARGES_BASE] end,
  [MV_OB_XOL_BASE] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [MV_OB_XOL_BASE] end,
  [MV_OB_LOSS_PRM] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [MV_OB_LOSS_PRM] end,
  [MV_OB_EXPENSE_PRM] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [MV_OB_EXPENSE_PRM] end,
  [MV_OB_WITHOLD_PRM] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [MV_OB_WITHOLD_PRM] end,
  [MV_OB_TAX_PRM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [MV_OB_TAX_PRM] end,
  [MV_OB_CHARGES_PRM] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [MV_OB_CHARGES_PRM] end,
  [MV_OB_XOL_PRM] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [MV_OB_XOL_PRM] end,
  [MV_TR_LOSS_ORG] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [MV_TR_LOSS_ORG] end,
  [MV_TR_EXPENSE_ORG] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [MV_TR_EXPENSE_ORG] end,
  [MV_TR_WITHOLD_ORG] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [MV_TR_WITHOLD_ORG] end,
  [MV_TR_TAX_ORG] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [MV_TR_TAX_ORG] end,
  [MV_TR_CHARGES_ORG] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [MV_TR_CHARGES_ORG] end,
  [MV_TR_XOL_ORG] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [MV_TR_XOL_ORG] end,
  [MV_TR_LOSS_BASE] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [MV_TR_LOSS_BASE] end,
  [MV_TR_EXPENSE_BASE] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [MV_TR_EXPENSE_BASE] end,
  [MV_TR_WITHOLD_BASE] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [MV_TR_WITHOLD_BASE] end,
  [MV_TR_TAX_BASE] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [MV_TR_TAX_BASE] end,
  [MV_TR_CHARGES_BASE] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [MV_TR_CHARGES_BASE] end,
  [MV_TR_XOL_BASE] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [MV_TR_XOL_BASE] end,
  [MV_TR_LOSS_PRM] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [MV_TR_LOSS_PRM] end,
  [MV_TR_EXPENSE_PRM] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [MV_TR_EXPENSE_PRM] end,
  [MV_TR_WITHOLD_PRM] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [MV_TR_WITHOLD_PRM] end,
  [MV_TR_TAX_PRM] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [MV_TR_TAX_PRM] end,
  [MV_TR_CHARGES_PRM] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [MV_TR_CHARGES_PRM] end,
  [MV_TR_XOL_PRM] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [MV_TR_XOL_PRM] end,
  [MV_PD_LOSS_ORG] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [MV_PD_LOSS_ORG] end,
  [MV_PD_EXPENSE_ORG] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [MV_PD_EXPENSE_ORG] end,
  [MV_PD_WITHOLD_ORG] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [MV_PD_WITHOLD_ORG] end,
  [MV_PD_TAX_ORG] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [MV_PD_TAX_ORG] end,
  [MV_PD_CHARGES_ORG] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [MV_PD_CHARGES_ORG] end,
  [MV_PD_XOL_ORG] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [MV_PD_XOL_ORG] end,
  [MV_PD_LOSS_BASE] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [MV_PD_LOSS_BASE] end,
  [MV_PD_EXPENSE_BASE] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [MV_PD_EXPENSE_BASE] end,
  [MV_PD_WITHOLD_BASE] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [MV_PD_WITHOLD_BASE] end,
  [MV_PD_TAX_BASE] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [MV_PD_TAX_BASE] end,
  [MV_PD_CHARGES_BASE] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [MV_PD_CHARGES_BASE] end,
  [MV_PD_XOL_BASE] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [MV_PD_XOL_BASE] end,
  [MV_PD_LOSS_PRM] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [MV_PD_LOSS_PRM] end,
  [MV_PD_EXPENSE_PRM] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [MV_PD_EXPENSE_PRM] end,
  [MV_PD_WITHOLD_PRM] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [MV_PD_WITHOLD_PRM] end,
  [MV_PD_TAX_PRM] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [MV_PD_TAX_PRM] end,
  [MV_PD_CHARGES_PRM] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [MV_PD_CHARGES_PRM] end,
  [MV_PD_XOL_PRM] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [MV_PD_XOL_PRM] end,
  [OUR_MV_OB_LOSS_ORG] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [OUR_MV_OB_LOSS_ORG] end,
  [OUR_MV_OB_EXPENSE_ORG] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [OUR_MV_OB_EXPENSE_ORG] end,
  [OUR_MV_OB_WITHOLD_ORG] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [OUR_MV_OB_WITHOLD_ORG] end,
  [OUR_MV_OB_TAX_ORG] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [OUR_MV_OB_TAX_ORG] end,
  [OUR_MV_OB_CHARGES_ORG] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [OUR_MV_OB_CHARGES_ORG] end,
  [OUR_MV_OB_XOL_ORG] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [OUR_MV_OB_XOL_ORG] end,
  [OUR_MV_OB_LOSS_BASE] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [OUR_MV_OB_LOSS_BASE] end,
  [OUR_MV_OB_EXPENSE_BASE] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [OUR_MV_OB_EXPENSE_BASE] end,
  [OUR_MV_OB_WITHOLD_BASE] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [OUR_MV_OB_WITHOLD_BASE] end,
  [OUR_MV_OB_TAX_BASE] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [OUR_MV_OB_TAX_BASE] end,
  [OUR_MV_OB_CHARGES_BASE] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [OUR_MV_OB_CHARGES_BASE] end,
  [OUR_MV_OB_XOL_BASE] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [OUR_MV_OB_XOL_BASE] end,
  [OUR_MV_OB_LOSS_PRM] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [OUR_MV_OB_LOSS_PRM] end,
  [OUR_MV_OB_EXPENSE_PRM] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [OUR_MV_OB_EXPENSE_PRM] end,
  [OUR_MV_OB_WITHOLD_PRM] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [OUR_MV_OB_WITHOLD_PRM] end,
  [OUR_MV_OB_TAX_PRM] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [OUR_MV_OB_TAX_PRM] end,
  [OUR_MV_OB_CHARGES_PRM] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [OUR_MV_OB_CHARGES_PRM] end,
  [OUR_MV_OB_XOL_PRM] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [OUR_MV_OB_XOL_PRM] end,
  [OUR_MV_TR_LOSS_ORG] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [OUR_MV_TR_LOSS_ORG] end,
  [OUR_MV_TR_EXPENSE_ORG] = case substring(@bitmap,12,1) & 8 when 8 then @c92 else [OUR_MV_TR_EXPENSE_ORG] end,
  [OUR_MV_TR_WITHOLD_ORG] = case substring(@bitmap,12,1) & 16 when 16 then @c93 else [OUR_MV_TR_WITHOLD_ORG] end,
  [OUR_MV_TR_TAX_ORG] = case substring(@bitmap,12,1) & 32 when 32 then @c94 else [OUR_MV_TR_TAX_ORG] end,
  [OUR_MV_TR_CHARGES_ORG] = case substring(@bitmap,12,1) & 64 when 64 then @c95 else [OUR_MV_TR_CHARGES_ORG] end,
  [OUR_MV_TR_XOL_ORG] = case substring(@bitmap,12,1) & 128 when 128 then @c96 else [OUR_MV_TR_XOL_ORG] end,
  [OUR_MV_TR_LOSS_BASE] = case substring(@bitmap,13,1) & 1 when 1 then @c97 else [OUR_MV_TR_LOSS_BASE] end,
  [OUR_MV_TR_EXPENSE_BASE] = case substring(@bitmap,13,1) & 2 when 2 then @c98 else [OUR_MV_TR_EXPENSE_BASE] end,
  [OUR_MV_TR_WITHOLD_BASE] = case substring(@bitmap,13,1) & 4 when 4 then @c99 else [OUR_MV_TR_WITHOLD_BASE] end,
  [OUR_MV_TR_TAX_BASE] = case substring(@bitmap,13,1) & 8 when 8 then @c100 else [OUR_MV_TR_TAX_BASE] end,
  [OUR_MV_TR_CHARGES_BASE] = case substring(@bitmap,13,1) & 16 when 16 then @c101 else [OUR_MV_TR_CHARGES_BASE] end,
  [OUR_MV_TR_XOL_BASE] = case substring(@bitmap,13,1) & 32 when 32 then @c102 else [OUR_MV_TR_XOL_BASE] end,
  [OUR_MV_TR_LOSS_PRM] = case substring(@bitmap,13,1) & 64 when 64 then @c103 else [OUR_MV_TR_LOSS_PRM] end,
  [OUR_MV_TR_EXPENSE_PRM] = case substring(@bitmap,13,1) & 128 when 128 then @c104 else [OUR_MV_TR_EXPENSE_PRM] end,
  [OUR_MV_TR_WITHOLD_PRM] = case substring(@bitmap,14,1) & 1 when 1 then @c105 else [OUR_MV_TR_WITHOLD_PRM] end,
  [OUR_MV_TR_TAX_PRM] = case substring(@bitmap,14,1) & 2 when 2 then @c106 else [OUR_MV_TR_TAX_PRM] end,
  [OUR_MV_TR_CHARGES_PRM] = case substring(@bitmap,14,1) & 4 when 4 then @c107 else [OUR_MV_TR_CHARGES_PRM] end,
  [OUR_MV_TR_XOL_PRM] = case substring(@bitmap,14,1) & 8 when 8 then @c108 else [OUR_MV_TR_XOL_PRM] end,
  [OUR_MV_PD_LOSS_ORG] = case substring(@bitmap,14,1) & 16 when 16 then @c109 else [OUR_MV_PD_LOSS_ORG] end,
  [OUR_MV_PD_EXPENSE_ORG] = case substring(@bitmap,14,1) & 32 when 32 then @c110 else [OUR_MV_PD_EXPENSE_ORG] end,
  [OUR_MV_PD_WITHOLD_ORG] = case substring(@bitmap,14,1) & 64 when 64 then @c111 else [OUR_MV_PD_WITHOLD_ORG] end,
  [OUR_MV_PD_TAX_ORG] = case substring(@bitmap,14,1) & 128 when 128 then @c112 else [OUR_MV_PD_TAX_ORG] end,
  [OUR_MV_PD_CHARGES_ORG] = case substring(@bitmap,15,1) & 1 when 1 then @c113 else [OUR_MV_PD_CHARGES_ORG] end,
  [OUR_MV_PD_XOL_ORG] = case substring(@bitmap,15,1) & 2 when 2 then @c114 else [OUR_MV_PD_XOL_ORG] end,
  [OUR_MV_PD_LOSS_BASE] = case substring(@bitmap,15,1) & 4 when 4 then @c115 else [OUR_MV_PD_LOSS_BASE] end,
  [OUR_MV_PD_EXPENSE_BASE] = case substring(@bitmap,15,1) & 8 when 8 then @c116 else [OUR_MV_PD_EXPENSE_BASE] end,
  [OUR_MV_PD_WITHOLD_BASE] = case substring(@bitmap,15,1) & 16 when 16 then @c117 else [OUR_MV_PD_WITHOLD_BASE] end,
  [OUR_MV_PD_TAX_BASE] = case substring(@bitmap,15,1) & 32 when 32 then @c118 else [OUR_MV_PD_TAX_BASE] end,
  [OUR_MV_PD_CHARGES_BASE] = case substring(@bitmap,15,1) & 64 when 64 then @c119 else [OUR_MV_PD_CHARGES_BASE] end,
  [OUR_MV_PD_XOL_BASE] = case substring(@bitmap,15,1) & 128 when 128 then @c120 else [OUR_MV_PD_XOL_BASE] end,
  [OUR_MV_PD_LOSS_PRM] = case substring(@bitmap,16,1) & 1 when 1 then @c121 else [OUR_MV_PD_LOSS_PRM] end,
  [OUR_MV_PD_EXPENSE_PRM] = case substring(@bitmap,16,1) & 2 when 2 then @c122 else [OUR_MV_PD_EXPENSE_PRM] end,
  [OUR_MV_PD_WITHOLD_PRM] = case substring(@bitmap,16,1) & 4 when 4 then @c123 else [OUR_MV_PD_WITHOLD_PRM] end,
  [OUR_MV_PD_TAX_PRM] = case substring(@bitmap,16,1) & 8 when 8 then @c124 else [OUR_MV_PD_TAX_PRM] end,
  [OUR_MV_PD_CHARGES_PRM] = case substring(@bitmap,16,1) & 16 when 16 then @c125 else [OUR_MV_PD_CHARGES_PRM] end,
  [OUR_MV_PD_XOL_PRM] = case substring(@bitmap,16,1) & 32 when 32 then @c126 else [OUR_MV_PD_XOL_PRM] end,
  [MV_RI_OB_LOSS_ORG] = case substring(@bitmap,16,1) & 64 when 64 then @c127 else [MV_RI_OB_LOSS_ORG] end,
  [MV_RI_OB_EXPENSE_ORG] = case substring(@bitmap,16,1) & 128 when 128 then @c128 else [MV_RI_OB_EXPENSE_ORG] end,
  [MV_RI_OB_WITHOLD_ORG] = case substring(@bitmap,17,1) & 1 when 1 then @c129 else [MV_RI_OB_WITHOLD_ORG] end,
  [MV_RI_OB_TAX_ORG] = case substring(@bitmap,17,1) & 2 when 2 then @c130 else [MV_RI_OB_TAX_ORG] end,
  [MV_RI_OB_CHARGES_ORG] = case substring(@bitmap,17,1) & 4 when 4 then @c131 else [MV_RI_OB_CHARGES_ORG] end,
  [MV_RI_OB_XOL_ORG] = case substring(@bitmap,17,1) & 8 when 8 then @c132 else [MV_RI_OB_XOL_ORG] end,
  [MV_RI_OB_LOSS_BASE] = case substring(@bitmap,17,1) & 16 when 16 then @c133 else [MV_RI_OB_LOSS_BASE] end,
  [MV_RI_OB_EXPENSE_BASE] = case substring(@bitmap,17,1) & 32 when 32 then @c134 else [MV_RI_OB_EXPENSE_BASE] end,
  [MV_RI_OB_WITHOLD_BASE] = case substring(@bitmap,17,1) & 64 when 64 then @c135 else [MV_RI_OB_WITHOLD_BASE] end,
  [MV_RI_OB_TAX_BASE] = case substring(@bitmap,17,1) & 128 when 128 then @c136 else [MV_RI_OB_TAX_BASE] end,
  [MV_RI_OB_CHARGES_BASE] = case substring(@bitmap,18,1) & 1 when 1 then @c137 else [MV_RI_OB_CHARGES_BASE] end,
  [MV_RI_OB_XOL_BASE] = case substring(@bitmap,18,1) & 2 when 2 then @c138 else [MV_RI_OB_XOL_BASE] end,
  [MV_RI_OB_LOSS_PRM] = case substring(@bitmap,18,1) & 4 when 4 then @c139 else [MV_RI_OB_LOSS_PRM] end,
  [MV_RI_OB_EXPENSE_PRM] = case substring(@bitmap,18,1) & 8 when 8 then @c140 else [MV_RI_OB_EXPENSE_PRM] end,
  [MV_RI_OB_WITHOLD_PRM] = case substring(@bitmap,18,1) & 16 when 16 then @c141 else [MV_RI_OB_WITHOLD_PRM] end,
  [MV_RI_OB_TAX_PRM] = case substring(@bitmap,18,1) & 32 when 32 then @c142 else [MV_RI_OB_TAX_PRM] end,
  [MV_RI_OB_CHARGES_PRM] = case substring(@bitmap,18,1) & 64 when 64 then @c143 else [MV_RI_OB_CHARGES_PRM] end,
  [MV_RI_OB_XOL_PRM] = case substring(@bitmap,18,1) & 128 when 128 then @c144 else [MV_RI_OB_XOL_PRM] end,
  [MV_RI_TR_LOSS_ORG] = case substring(@bitmap,19,1) & 1 when 1 then @c145 else [MV_RI_TR_LOSS_ORG] end,
  [MV_RI_TR_EXPENSE_ORG] = case substring(@bitmap,19,1) & 2 when 2 then @c146 else [MV_RI_TR_EXPENSE_ORG] end,
  [MV_RI_TR_WITHOLD_ORG] = case substring(@bitmap,19,1) & 4 when 4 then @c147 else [MV_RI_TR_WITHOLD_ORG] end,
  [MV_RI_TR_TAX_ORG] = case substring(@bitmap,19,1) & 8 when 8 then @c148 else [MV_RI_TR_TAX_ORG] end,
  [MV_RI_TR_CHARGES_ORG] = case substring(@bitmap,19,1) & 16 when 16 then @c149 else [MV_RI_TR_CHARGES_ORG] end,
  [MV_RI_TR_XOL_ORG] = case substring(@bitmap,19,1) & 32 when 32 then @c150 else [MV_RI_TR_XOL_ORG] end,
  [MV_RI_TR_LOSS_BASE] = case substring(@bitmap,19,1) & 64 when 64 then @c151 else [MV_RI_TR_LOSS_BASE] end,
  [MV_RI_TR_EXPENSE_BASE] = case substring(@bitmap,19,1) & 128 when 128 then @c152 else [MV_RI_TR_EXPENSE_BASE] end,
  [MV_RI_TR_WITHOLD_BASE] = case substring(@bitmap,20,1) & 1 when 1 then @c153 else [MV_RI_TR_WITHOLD_BASE] end,
  [MV_RI_TR_TAX_BASE] = case substring(@bitmap,20,1) & 2 when 2 then @c154 else [MV_RI_TR_TAX_BASE] end,
  [MV_RI_TR_CHARGES_BASE] = case substring(@bitmap,20,1) & 4 when 4 then @c155 else [MV_RI_TR_CHARGES_BASE] end,
  [MV_RI_TR_XOL_BASE] = case substring(@bitmap,20,1) & 8 when 8 then @c156 else [MV_RI_TR_XOL_BASE] end,
  [MV_RI_TR_LOSS_PRM] = case substring(@bitmap,20,1) & 16 when 16 then @c157 else [MV_RI_TR_LOSS_PRM] end,
  [MV_RI_TR_EXPENSE_PRM] = case substring(@bitmap,20,1) & 32 when 32 then @c158 else [MV_RI_TR_EXPENSE_PRM] end,
  [MV_RI_TR_WITHOLD_PRM] = case substring(@bitmap,20,1) & 64 when 64 then @c159 else [MV_RI_TR_WITHOLD_PRM] end,
  [MV_RI_TR_TAX_PRM] = case substring(@bitmap,20,1) & 128 when 128 then @c160 else [MV_RI_TR_TAX_PRM] end,
  [MV_RI_TR_CHARGES_PRM] = case substring(@bitmap,21,1) & 1 when 1 then @c161 else [MV_RI_TR_CHARGES_PRM] end,
  [MV_RI_TR_XOL_PRM] = case substring(@bitmap,21,1) & 2 when 2 then @c162 else [MV_RI_TR_XOL_PRM] end,
  [MV_RI_PD_LOSS_ORG] = case substring(@bitmap,21,1) & 4 when 4 then @c163 else [MV_RI_PD_LOSS_ORG] end,
  [MV_RI_PD_EXPENSE_ORG] = case substring(@bitmap,21,1) & 8 when 8 then @c164 else [MV_RI_PD_EXPENSE_ORG] end,
  [MV_RI_PD_WITHOLD_ORG] = case substring(@bitmap,21,1) & 16 when 16 then @c165 else [MV_RI_PD_WITHOLD_ORG] end,
  [MV_RI_PD_TAX_ORG] = case substring(@bitmap,21,1) & 32 when 32 then @c166 else [MV_RI_PD_TAX_ORG] end,
  [MV_RI_PD_CHARGES_ORG] = case substring(@bitmap,21,1) & 64 when 64 then @c167 else [MV_RI_PD_CHARGES_ORG] end,
  [MV_RI_PD_XOL_ORG] = case substring(@bitmap,21,1) & 128 when 128 then @c168 else [MV_RI_PD_XOL_ORG] end,
  [MV_RI_PD_LOSS_BASE] = case substring(@bitmap,22,1) & 1 when 1 then @c169 else [MV_RI_PD_LOSS_BASE] end,
  [MV_RI_PD_EXPENSE_BASE] = case substring(@bitmap,22,1) & 2 when 2 then @c170 else [MV_RI_PD_EXPENSE_BASE] end,
  [MV_RI_PD_WITHOLD_BASE] = case substring(@bitmap,22,1) & 4 when 4 then @c171 else [MV_RI_PD_WITHOLD_BASE] end,
  [MV_RI_PD_TAX_BASE] = case substring(@bitmap,22,1) & 8 when 8 then @c172 else [MV_RI_PD_TAX_BASE] end,
  [MV_RI_PD_CHARGES_BASE] = case substring(@bitmap,22,1) & 16 when 16 then @c173 else [MV_RI_PD_CHARGES_BASE] end,
  [MV_RI_PD_XOL_BASE] = case substring(@bitmap,22,1) & 32 when 32 then @c174 else [MV_RI_PD_XOL_BASE] end,
  [MV_RI_PD_LOSS_PRM] = case substring(@bitmap,22,1) & 64 when 64 then @c175 else [MV_RI_PD_LOSS_PRM] end,
  [MV_RI_PD_EXPENSE_PRM] = case substring(@bitmap,22,1) & 128 when 128 then @c176 else [MV_RI_PD_EXPENSE_PRM] end,
  [MV_RI_PD_WITHOLD_PRM] = case substring(@bitmap,23,1) & 1 when 1 then @c177 else [MV_RI_PD_WITHOLD_PRM] end,
  [MV_RI_PD_TAX_PRM] = case substring(@bitmap,23,1) & 2 when 2 then @c178 else [MV_RI_PD_TAX_PRM] end,
  [MV_RI_PD_CHARGES_PRM] = case substring(@bitmap,23,1) & 4 when 4 then @c179 else [MV_RI_PD_CHARGES_PRM] end,
  [MV_RI_PD_XOL_PRM] = case substring(@bitmap,23,1) & 8 when 8 then @c180 else [MV_RI_PD_XOL_PRM] end,
  [ENTRY_TERM] = case substring(@bitmap,23,1) & 16 when 16 then @c181 else [ENTRY_TERM] end,
  [IADES_REASON] = case substring(@bitmap,23,1) & 32 when 32 then @c182 else [IADES_REASON] end,
  [LAST_RI_MVMT] = case substring(@bitmap,23,1) & 64 when 64 then @c183 else [LAST_RI_MVMT] end,
  [TTY_CLM_EXT] = case substring(@bitmap,23,1) & 128 when 128 then @c184 else [TTY_CLM_EXT] end,
  [CORR] = case substring(@bitmap,24,1) & 1 when 1 then @c185 else [CORR] end,
  [RITEXT] = case substring(@bitmap,24,1) & 2 when 2 then @c186 else [RITEXT] end,
  [REGISTRATIONDATE] = case substring(@bitmap,24,1) & 4 when 4 then @c187 else [REGISTRATIONDATE] end,
  [AUTHID] = case substring(@bitmap,24,1) & 8 when 8 then @c188 else [AUTHID] end,
  [AUTHSTATUS] = case substring(@bitmap,24,1) & 16 when 16 then @c189 else [AUTHSTATUS] end,
  [XOL_CURR] = case substring(@bitmap,24,1) & 32 when 32 then @c190 else [XOL_CURR] end,
  [XOL_CURR_RATE] = case substring(@bitmap,24,1) & 64 when 64 then @c191 else [XOL_CURR_RATE] end,
  [SAL_CURR] = case substring(@bitmap,24,1) & 128 when 128 then @c192 else [SAL_CURR] end,
  [SAL_CURR_RATE] = case substring(@bitmap,25,1) & 1 when 1 then @c193 else [SAL_CURR_RATE] end,
  [SUBMOVTTYPE] = case substring(@bitmap,25,1) & 2 when 2 then @c194 else [SUBMOVTTYPE] end,
  [NEXTMOVT] = case substring(@bitmap,25,1) & 4 when 4 then @c195 else [NEXTMOVT] end,
  [REMARKS2] = case substring(@bitmap,25,1) & 8 when 8 then @c196 else [REMARKS2] end,
  [CHANGEDATEFLAG] = case substring(@bitmap,25,1) & 16 when 16 then @c197 else [CHANGEDATEFLAG] end,
  [FASTTRACK] = case substring(@bitmap,25,1) & 32 when 32 then @c198 else [FASTTRACK] end,
  [OVERWRITTENFLAG] = case substring(@bitmap,25,1) & 64 when 64 then @c199 else [OVERWRITTENFLAG] end,
  [PAY_CURR] = case substring(@bitmap,25,1) & 128 when 128 then @c200 else [PAY_CURR] end,
  [PAY_CURR_RATE] = case substring(@bitmap,26,1) & 1 when 1 then @c201 else [PAY_CURR_RATE] end,
  [REGISTRATIONTIME] = case substring(@bitmap,26,1) & 2 when 2 then @c202 else [REGISTRATIONTIME] end,
  [ITEMSIRESERVEFLAG] = case substring(@bitmap,26,1) & 4 when 4 then @c203 else [ITEMSIRESERVEFLAG] end,
  [ACCUMULATIONAMOUNT] = case substring(@bitmap,26,1) & 8 when 8 then @c204 else [ACCUMULATIONAMOUNT] end,
  [ACCUMULATION_CURR] = case substring(@bitmap,26,1) & 16 when 16 then @c205 else [ACCUMULATION_CURR] end,
  [ACCUMULATION_CURR_RATE] = case substring(@bitmap,26,1) & 32 when 32 then @c206 else [ACCUMULATION_CURR_RATE] end,
  [AUTH_APPROVER] = case substring(@bitmap,26,1) & 64 when 64 then @c207 else [AUTH_APPROVER] end,
  [CLAIMPROCESSSTATUS] = case substring(@bitmap,26,1) & 128 when 128 then @c208 else [CLAIMPROCESSSTATUS] end   where [CLAIMNO] = @pkc1
  and [MVMTNO] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[MVMTNO] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_M_CMOVT]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[FICC_M_CMOVT] set
  [MVMTTYPE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [MVMTTYPE] end,
  [ENTRYDATE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [ENTRYDATE] end,
  [ENTRYOPERATOR] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [ENTRYOPERATOR] end,
  [ENTRYTIME] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [ENTRYTIME] end,
  [STATUSCD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [STATUSCD] end,
  [MOVEMENTDATE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [MOVEMENTDATE] end,
  [LASTHEADERMOVEMENT] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [LASTHEADERMOVEMENT] end,
  [REASONCD] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [REASONCD] end,
  [TREATYCLAIMEXTR] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [TREATYCLAIMEXTR] end,
  [CHANGEDATE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [CHANGEDATE] end,
  [CHANGETIME] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [CHANGETIME] end,
  [CHANGEBY] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [CHANGEBY] end,
  [REMARKS1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [REMARKS1] end,
  [RI_TEXT] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [RI_TEXT] end,
  [SALV_EST] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [SALV_EST] end,
  [XOL_EST] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [XOL_EST] end,
  [MV_OB_LOSS_ORG] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [MV_OB_LOSS_ORG] end,
  [MV_OB_EXPENSE_ORG] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [MV_OB_EXPENSE_ORG] end,
  [MV_OB_WITHOLD_ORG] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [MV_OB_WITHOLD_ORG] end,
  [MV_OB_TAX_ORG] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [MV_OB_TAX_ORG] end,
  [MV_OB_CHARGES_ORG] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [MV_OB_CHARGES_ORG] end,
  [MV_OB_XOL_ORG] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [MV_OB_XOL_ORG] end,
  [MV_OB_LOSS_BASE] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [MV_OB_LOSS_BASE] end,
  [MV_OB_EXPENSE_BASE] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [MV_OB_EXPENSE_BASE] end,
  [MV_OB_WITHOLD_BASE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [MV_OB_WITHOLD_BASE] end,
  [MV_OB_TAX_BASE] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [MV_OB_TAX_BASE] end,
  [MV_OB_CHARGES_BASE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [MV_OB_CHARGES_BASE] end,
  [MV_OB_XOL_BASE] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [MV_OB_XOL_BASE] end,
  [MV_OB_LOSS_PRM] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [MV_OB_LOSS_PRM] end,
  [MV_OB_EXPENSE_PRM] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [MV_OB_EXPENSE_PRM] end,
  [MV_OB_WITHOLD_PRM] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [MV_OB_WITHOLD_PRM] end,
  [MV_OB_TAX_PRM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [MV_OB_TAX_PRM] end,
  [MV_OB_CHARGES_PRM] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [MV_OB_CHARGES_PRM] end,
  [MV_OB_XOL_PRM] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [MV_OB_XOL_PRM] end,
  [MV_TR_LOSS_ORG] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [MV_TR_LOSS_ORG] end,
  [MV_TR_EXPENSE_ORG] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [MV_TR_EXPENSE_ORG] end,
  [MV_TR_WITHOLD_ORG] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [MV_TR_WITHOLD_ORG] end,
  [MV_TR_TAX_ORG] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [MV_TR_TAX_ORG] end,
  [MV_TR_CHARGES_ORG] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [MV_TR_CHARGES_ORG] end,
  [MV_TR_XOL_ORG] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [MV_TR_XOL_ORG] end,
  [MV_TR_LOSS_BASE] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [MV_TR_LOSS_BASE] end,
  [MV_TR_EXPENSE_BASE] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [MV_TR_EXPENSE_BASE] end,
  [MV_TR_WITHOLD_BASE] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [MV_TR_WITHOLD_BASE] end,
  [MV_TR_TAX_BASE] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [MV_TR_TAX_BASE] end,
  [MV_TR_CHARGES_BASE] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [MV_TR_CHARGES_BASE] end,
  [MV_TR_XOL_BASE] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [MV_TR_XOL_BASE] end,
  [MV_TR_LOSS_PRM] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [MV_TR_LOSS_PRM] end,
  [MV_TR_EXPENSE_PRM] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [MV_TR_EXPENSE_PRM] end,
  [MV_TR_WITHOLD_PRM] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [MV_TR_WITHOLD_PRM] end,
  [MV_TR_TAX_PRM] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [MV_TR_TAX_PRM] end,
  [MV_TR_CHARGES_PRM] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [MV_TR_CHARGES_PRM] end,
  [MV_TR_XOL_PRM] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [MV_TR_XOL_PRM] end,
  [MV_PD_LOSS_ORG] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [MV_PD_LOSS_ORG] end,
  [MV_PD_EXPENSE_ORG] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [MV_PD_EXPENSE_ORG] end,
  [MV_PD_WITHOLD_ORG] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [MV_PD_WITHOLD_ORG] end,
  [MV_PD_TAX_ORG] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [MV_PD_TAX_ORG] end,
  [MV_PD_CHARGES_ORG] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [MV_PD_CHARGES_ORG] end,
  [MV_PD_XOL_ORG] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [MV_PD_XOL_ORG] end,
  [MV_PD_LOSS_BASE] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [MV_PD_LOSS_BASE] end,
  [MV_PD_EXPENSE_BASE] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [MV_PD_EXPENSE_BASE] end,
  [MV_PD_WITHOLD_BASE] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [MV_PD_WITHOLD_BASE] end,
  [MV_PD_TAX_BASE] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [MV_PD_TAX_BASE] end,
  [MV_PD_CHARGES_BASE] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [MV_PD_CHARGES_BASE] end,
  [MV_PD_XOL_BASE] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [MV_PD_XOL_BASE] end,
  [MV_PD_LOSS_PRM] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [MV_PD_LOSS_PRM] end,
  [MV_PD_EXPENSE_PRM] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [MV_PD_EXPENSE_PRM] end,
  [MV_PD_WITHOLD_PRM] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [MV_PD_WITHOLD_PRM] end,
  [MV_PD_TAX_PRM] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [MV_PD_TAX_PRM] end,
  [MV_PD_CHARGES_PRM] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [MV_PD_CHARGES_PRM] end,
  [MV_PD_XOL_PRM] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [MV_PD_XOL_PRM] end,
  [OUR_MV_OB_LOSS_ORG] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [OUR_MV_OB_LOSS_ORG] end,
  [OUR_MV_OB_EXPENSE_ORG] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [OUR_MV_OB_EXPENSE_ORG] end,
  [OUR_MV_OB_WITHOLD_ORG] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [OUR_MV_OB_WITHOLD_ORG] end,
  [OUR_MV_OB_TAX_ORG] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [OUR_MV_OB_TAX_ORG] end,
  [OUR_MV_OB_CHARGES_ORG] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [OUR_MV_OB_CHARGES_ORG] end,
  [OUR_MV_OB_XOL_ORG] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [OUR_MV_OB_XOL_ORG] end,
  [OUR_MV_OB_LOSS_BASE] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [OUR_MV_OB_LOSS_BASE] end,
  [OUR_MV_OB_EXPENSE_BASE] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [OUR_MV_OB_EXPENSE_BASE] end,
  [OUR_MV_OB_WITHOLD_BASE] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [OUR_MV_OB_WITHOLD_BASE] end,
  [OUR_MV_OB_TAX_BASE] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [OUR_MV_OB_TAX_BASE] end,
  [OUR_MV_OB_CHARGES_BASE] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [OUR_MV_OB_CHARGES_BASE] end,
  [OUR_MV_OB_XOL_BASE] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [OUR_MV_OB_XOL_BASE] end,
  [OUR_MV_OB_LOSS_PRM] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [OUR_MV_OB_LOSS_PRM] end,
  [OUR_MV_OB_EXPENSE_PRM] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [OUR_MV_OB_EXPENSE_PRM] end,
  [OUR_MV_OB_WITHOLD_PRM] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [OUR_MV_OB_WITHOLD_PRM] end,
  [OUR_MV_OB_TAX_PRM] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [OUR_MV_OB_TAX_PRM] end,
  [OUR_MV_OB_CHARGES_PRM] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [OUR_MV_OB_CHARGES_PRM] end,
  [OUR_MV_OB_XOL_PRM] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [OUR_MV_OB_XOL_PRM] end,
  [OUR_MV_TR_LOSS_ORG] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [OUR_MV_TR_LOSS_ORG] end,
  [OUR_MV_TR_EXPENSE_ORG] = case substring(@bitmap,12,1) & 8 when 8 then @c92 else [OUR_MV_TR_EXPENSE_ORG] end,
  [OUR_MV_TR_WITHOLD_ORG] = case substring(@bitmap,12,1) & 16 when 16 then @c93 else [OUR_MV_TR_WITHOLD_ORG] end,
  [OUR_MV_TR_TAX_ORG] = case substring(@bitmap,12,1) & 32 when 32 then @c94 else [OUR_MV_TR_TAX_ORG] end,
  [OUR_MV_TR_CHARGES_ORG] = case substring(@bitmap,12,1) & 64 when 64 then @c95 else [OUR_MV_TR_CHARGES_ORG] end,
  [OUR_MV_TR_XOL_ORG] = case substring(@bitmap,12,1) & 128 when 128 then @c96 else [OUR_MV_TR_XOL_ORG] end,
  [OUR_MV_TR_LOSS_BASE] = case substring(@bitmap,13,1) & 1 when 1 then @c97 else [OUR_MV_TR_LOSS_BASE] end,
  [OUR_MV_TR_EXPENSE_BASE] = case substring(@bitmap,13,1) & 2 when 2 then @c98 else [OUR_MV_TR_EXPENSE_BASE] end,
  [OUR_MV_TR_WITHOLD_BASE] = case substring(@bitmap,13,1) & 4 when 4 then @c99 else [OUR_MV_TR_WITHOLD_BASE] end,
  [OUR_MV_TR_TAX_BASE] = case substring(@bitmap,13,1) & 8 when 8 then @c100 else [OUR_MV_TR_TAX_BASE] end,
  [OUR_MV_TR_CHARGES_BASE] = case substring(@bitmap,13,1) & 16 when 16 then @c101 else [OUR_MV_TR_CHARGES_BASE] end,
  [OUR_MV_TR_XOL_BASE] = case substring(@bitmap,13,1) & 32 when 32 then @c102 else [OUR_MV_TR_XOL_BASE] end,
  [OUR_MV_TR_LOSS_PRM] = case substring(@bitmap,13,1) & 64 when 64 then @c103 else [OUR_MV_TR_LOSS_PRM] end,
  [OUR_MV_TR_EXPENSE_PRM] = case substring(@bitmap,13,1) & 128 when 128 then @c104 else [OUR_MV_TR_EXPENSE_PRM] end,
  [OUR_MV_TR_WITHOLD_PRM] = case substring(@bitmap,14,1) & 1 when 1 then @c105 else [OUR_MV_TR_WITHOLD_PRM] end,
  [OUR_MV_TR_TAX_PRM] = case substring(@bitmap,14,1) & 2 when 2 then @c106 else [OUR_MV_TR_TAX_PRM] end,
  [OUR_MV_TR_CHARGES_PRM] = case substring(@bitmap,14,1) & 4 when 4 then @c107 else [OUR_MV_TR_CHARGES_PRM] end,
  [OUR_MV_TR_XOL_PRM] = case substring(@bitmap,14,1) & 8 when 8 then @c108 else [OUR_MV_TR_XOL_PRM] end,
  [OUR_MV_PD_LOSS_ORG] = case substring(@bitmap,14,1) & 16 when 16 then @c109 else [OUR_MV_PD_LOSS_ORG] end,
  [OUR_MV_PD_EXPENSE_ORG] = case substring(@bitmap,14,1) & 32 when 32 then @c110 else [OUR_MV_PD_EXPENSE_ORG] end,
  [OUR_MV_PD_WITHOLD_ORG] = case substring(@bitmap,14,1) & 64 when 64 then @c111 else [OUR_MV_PD_WITHOLD_ORG] end,
  [OUR_MV_PD_TAX_ORG] = case substring(@bitmap,14,1) & 128 when 128 then @c112 else [OUR_MV_PD_TAX_ORG] end,
  [OUR_MV_PD_CHARGES_ORG] = case substring(@bitmap,15,1) & 1 when 1 then @c113 else [OUR_MV_PD_CHARGES_ORG] end,
  [OUR_MV_PD_XOL_ORG] = case substring(@bitmap,15,1) & 2 when 2 then @c114 else [OUR_MV_PD_XOL_ORG] end,
  [OUR_MV_PD_LOSS_BASE] = case substring(@bitmap,15,1) & 4 when 4 then @c115 else [OUR_MV_PD_LOSS_BASE] end,
  [OUR_MV_PD_EXPENSE_BASE] = case substring(@bitmap,15,1) & 8 when 8 then @c116 else [OUR_MV_PD_EXPENSE_BASE] end,
  [OUR_MV_PD_WITHOLD_BASE] = case substring(@bitmap,15,1) & 16 when 16 then @c117 else [OUR_MV_PD_WITHOLD_BASE] end,
  [OUR_MV_PD_TAX_BASE] = case substring(@bitmap,15,1) & 32 when 32 then @c118 else [OUR_MV_PD_TAX_BASE] end,
  [OUR_MV_PD_CHARGES_BASE] = case substring(@bitmap,15,1) & 64 when 64 then @c119 else [OUR_MV_PD_CHARGES_BASE] end,
  [OUR_MV_PD_XOL_BASE] = case substring(@bitmap,15,1) & 128 when 128 then @c120 else [OUR_MV_PD_XOL_BASE] end,
  [OUR_MV_PD_LOSS_PRM] = case substring(@bitmap,16,1) & 1 when 1 then @c121 else [OUR_MV_PD_LOSS_PRM] end,
  [OUR_MV_PD_EXPENSE_PRM] = case substring(@bitmap,16,1) & 2 when 2 then @c122 else [OUR_MV_PD_EXPENSE_PRM] end,
  [OUR_MV_PD_WITHOLD_PRM] = case substring(@bitmap,16,1) & 4 when 4 then @c123 else [OUR_MV_PD_WITHOLD_PRM] end,
  [OUR_MV_PD_TAX_PRM] = case substring(@bitmap,16,1) & 8 when 8 then @c124 else [OUR_MV_PD_TAX_PRM] end,
  [OUR_MV_PD_CHARGES_PRM] = case substring(@bitmap,16,1) & 16 when 16 then @c125 else [OUR_MV_PD_CHARGES_PRM] end,
  [OUR_MV_PD_XOL_PRM] = case substring(@bitmap,16,1) & 32 when 32 then @c126 else [OUR_MV_PD_XOL_PRM] end,
  [MV_RI_OB_LOSS_ORG] = case substring(@bitmap,16,1) & 64 when 64 then @c127 else [MV_RI_OB_LOSS_ORG] end,
  [MV_RI_OB_EXPENSE_ORG] = case substring(@bitmap,16,1) & 128 when 128 then @c128 else [MV_RI_OB_EXPENSE_ORG] end,
  [MV_RI_OB_WITHOLD_ORG] = case substring(@bitmap,17,1) & 1 when 1 then @c129 else [MV_RI_OB_WITHOLD_ORG] end,
  [MV_RI_OB_TAX_ORG] = case substring(@bitmap,17,1) & 2 when 2 then @c130 else [MV_RI_OB_TAX_ORG] end,
  [MV_RI_OB_CHARGES_ORG] = case substring(@bitmap,17,1) & 4 when 4 then @c131 else [MV_RI_OB_CHARGES_ORG] end,
  [MV_RI_OB_XOL_ORG] = case substring(@bitmap,17,1) & 8 when 8 then @c132 else [MV_RI_OB_XOL_ORG] end,
  [MV_RI_OB_LOSS_BASE] = case substring(@bitmap,17,1) & 16 when 16 then @c133 else [MV_RI_OB_LOSS_BASE] end,
  [MV_RI_OB_EXPENSE_BASE] = case substring(@bitmap,17,1) & 32 when 32 then @c134 else [MV_RI_OB_EXPENSE_BASE] end,
  [MV_RI_OB_WITHOLD_BASE] = case substring(@bitmap,17,1) & 64 when 64 then @c135 else [MV_RI_OB_WITHOLD_BASE] end,
  [MV_RI_OB_TAX_BASE] = case substring(@bitmap,17,1) & 128 when 128 then @c136 else [MV_RI_OB_TAX_BASE] end,
  [MV_RI_OB_CHARGES_BASE] = case substring(@bitmap,18,1) & 1 when 1 then @c137 else [MV_RI_OB_CHARGES_BASE] end,
  [MV_RI_OB_XOL_BASE] = case substring(@bitmap,18,1) & 2 when 2 then @c138 else [MV_RI_OB_XOL_BASE] end,
  [MV_RI_OB_LOSS_PRM] = case substring(@bitmap,18,1) & 4 when 4 then @c139 else [MV_RI_OB_LOSS_PRM] end,
  [MV_RI_OB_EXPENSE_PRM] = case substring(@bitmap,18,1) & 8 when 8 then @c140 else [MV_RI_OB_EXPENSE_PRM] end,
  [MV_RI_OB_WITHOLD_PRM] = case substring(@bitmap,18,1) & 16 when 16 then @c141 else [MV_RI_OB_WITHOLD_PRM] end,
  [MV_RI_OB_TAX_PRM] = case substring(@bitmap,18,1) & 32 when 32 then @c142 else [MV_RI_OB_TAX_PRM] end,
  [MV_RI_OB_CHARGES_PRM] = case substring(@bitmap,18,1) & 64 when 64 then @c143 else [MV_RI_OB_CHARGES_PRM] end,
  [MV_RI_OB_XOL_PRM] = case substring(@bitmap,18,1) & 128 when 128 then @c144 else [MV_RI_OB_XOL_PRM] end,
  [MV_RI_TR_LOSS_ORG] = case substring(@bitmap,19,1) & 1 when 1 then @c145 else [MV_RI_TR_LOSS_ORG] end,
  [MV_RI_TR_EXPENSE_ORG] = case substring(@bitmap,19,1) & 2 when 2 then @c146 else [MV_RI_TR_EXPENSE_ORG] end,
  [MV_RI_TR_WITHOLD_ORG] = case substring(@bitmap,19,1) & 4 when 4 then @c147 else [MV_RI_TR_WITHOLD_ORG] end,
  [MV_RI_TR_TAX_ORG] = case substring(@bitmap,19,1) & 8 when 8 then @c148 else [MV_RI_TR_TAX_ORG] end,
  [MV_RI_TR_CHARGES_ORG] = case substring(@bitmap,19,1) & 16 when 16 then @c149 else [MV_RI_TR_CHARGES_ORG] end,
  [MV_RI_TR_XOL_ORG] = case substring(@bitmap,19,1) & 32 when 32 then @c150 else [MV_RI_TR_XOL_ORG] end,
  [MV_RI_TR_LOSS_BASE] = case substring(@bitmap,19,1) & 64 when 64 then @c151 else [MV_RI_TR_LOSS_BASE] end,
  [MV_RI_TR_EXPENSE_BASE] = case substring(@bitmap,19,1) & 128 when 128 then @c152 else [MV_RI_TR_EXPENSE_BASE] end,
  [MV_RI_TR_WITHOLD_BASE] = case substring(@bitmap,20,1) & 1 when 1 then @c153 else [MV_RI_TR_WITHOLD_BASE] end,
  [MV_RI_TR_TAX_BASE] = case substring(@bitmap,20,1) & 2 when 2 then @c154 else [MV_RI_TR_TAX_BASE] end,
  [MV_RI_TR_CHARGES_BASE] = case substring(@bitmap,20,1) & 4 when 4 then @c155 else [MV_RI_TR_CHARGES_BASE] end,
  [MV_RI_TR_XOL_BASE] = case substring(@bitmap,20,1) & 8 when 8 then @c156 else [MV_RI_TR_XOL_BASE] end,
  [MV_RI_TR_LOSS_PRM] = case substring(@bitmap,20,1) & 16 when 16 then @c157 else [MV_RI_TR_LOSS_PRM] end,
  [MV_RI_TR_EXPENSE_PRM] = case substring(@bitmap,20,1) & 32 when 32 then @c158 else [MV_RI_TR_EXPENSE_PRM] end,
  [MV_RI_TR_WITHOLD_PRM] = case substring(@bitmap,20,1) & 64 when 64 then @c159 else [MV_RI_TR_WITHOLD_PRM] end,
  [MV_RI_TR_TAX_PRM] = case substring(@bitmap,20,1) & 128 when 128 then @c160 else [MV_RI_TR_TAX_PRM] end,
  [MV_RI_TR_CHARGES_PRM] = case substring(@bitmap,21,1) & 1 when 1 then @c161 else [MV_RI_TR_CHARGES_PRM] end,
  [MV_RI_TR_XOL_PRM] = case substring(@bitmap,21,1) & 2 when 2 then @c162 else [MV_RI_TR_XOL_PRM] end,
  [MV_RI_PD_LOSS_ORG] = case substring(@bitmap,21,1) & 4 when 4 then @c163 else [MV_RI_PD_LOSS_ORG] end,
  [MV_RI_PD_EXPENSE_ORG] = case substring(@bitmap,21,1) & 8 when 8 then @c164 else [MV_RI_PD_EXPENSE_ORG] end,
  [MV_RI_PD_WITHOLD_ORG] = case substring(@bitmap,21,1) & 16 when 16 then @c165 else [MV_RI_PD_WITHOLD_ORG] end,
  [MV_RI_PD_TAX_ORG] = case substring(@bitmap,21,1) & 32 when 32 then @c166 else [MV_RI_PD_TAX_ORG] end,
  [MV_RI_PD_CHARGES_ORG] = case substring(@bitmap,21,1) & 64 when 64 then @c167 else [MV_RI_PD_CHARGES_ORG] end,
  [MV_RI_PD_XOL_ORG] = case substring(@bitmap,21,1) & 128 when 128 then @c168 else [MV_RI_PD_XOL_ORG] end,
  [MV_RI_PD_LOSS_BASE] = case substring(@bitmap,22,1) & 1 when 1 then @c169 else [MV_RI_PD_LOSS_BASE] end,
  [MV_RI_PD_EXPENSE_BASE] = case substring(@bitmap,22,1) & 2 when 2 then @c170 else [MV_RI_PD_EXPENSE_BASE] end,
  [MV_RI_PD_WITHOLD_BASE] = case substring(@bitmap,22,1) & 4 when 4 then @c171 else [MV_RI_PD_WITHOLD_BASE] end,
  [MV_RI_PD_TAX_BASE] = case substring(@bitmap,22,1) & 8 when 8 then @c172 else [MV_RI_PD_TAX_BASE] end,
  [MV_RI_PD_CHARGES_BASE] = case substring(@bitmap,22,1) & 16 when 16 then @c173 else [MV_RI_PD_CHARGES_BASE] end,
  [MV_RI_PD_XOL_BASE] = case substring(@bitmap,22,1) & 32 when 32 then @c174 else [MV_RI_PD_XOL_BASE] end,
  [MV_RI_PD_LOSS_PRM] = case substring(@bitmap,22,1) & 64 when 64 then @c175 else [MV_RI_PD_LOSS_PRM] end,
  [MV_RI_PD_EXPENSE_PRM] = case substring(@bitmap,22,1) & 128 when 128 then @c176 else [MV_RI_PD_EXPENSE_PRM] end,
  [MV_RI_PD_WITHOLD_PRM] = case substring(@bitmap,23,1) & 1 when 1 then @c177 else [MV_RI_PD_WITHOLD_PRM] end,
  [MV_RI_PD_TAX_PRM] = case substring(@bitmap,23,1) & 2 when 2 then @c178 else [MV_RI_PD_TAX_PRM] end,
  [MV_RI_PD_CHARGES_PRM] = case substring(@bitmap,23,1) & 4 when 4 then @c179 else [MV_RI_PD_CHARGES_PRM] end,
  [MV_RI_PD_XOL_PRM] = case substring(@bitmap,23,1) & 8 when 8 then @c180 else [MV_RI_PD_XOL_PRM] end,
  [ENTRY_TERM] = case substring(@bitmap,23,1) & 16 when 16 then @c181 else [ENTRY_TERM] end,
  [IADES_REASON] = case substring(@bitmap,23,1) & 32 when 32 then @c182 else [IADES_REASON] end,
  [LAST_RI_MVMT] = case substring(@bitmap,23,1) & 64 when 64 then @c183 else [LAST_RI_MVMT] end,
  [TTY_CLM_EXT] = case substring(@bitmap,23,1) & 128 when 128 then @c184 else [TTY_CLM_EXT] end,
  [CORR] = case substring(@bitmap,24,1) & 1 when 1 then @c185 else [CORR] end,
  [RITEXT] = case substring(@bitmap,24,1) & 2 when 2 then @c186 else [RITEXT] end,
  [REGISTRATIONDATE] = case substring(@bitmap,24,1) & 4 when 4 then @c187 else [REGISTRATIONDATE] end,
  [AUTHID] = case substring(@bitmap,24,1) & 8 when 8 then @c188 else [AUTHID] end,
  [AUTHSTATUS] = case substring(@bitmap,24,1) & 16 when 16 then @c189 else [AUTHSTATUS] end,
  [XOL_CURR] = case substring(@bitmap,24,1) & 32 when 32 then @c190 else [XOL_CURR] end,
  [XOL_CURR_RATE] = case substring(@bitmap,24,1) & 64 when 64 then @c191 else [XOL_CURR_RATE] end,
  [SAL_CURR] = case substring(@bitmap,24,1) & 128 when 128 then @c192 else [SAL_CURR] end,
  [SAL_CURR_RATE] = case substring(@bitmap,25,1) & 1 when 1 then @c193 else [SAL_CURR_RATE] end,
  [SUBMOVTTYPE] = case substring(@bitmap,25,1) & 2 when 2 then @c194 else [SUBMOVTTYPE] end,
  [NEXTMOVT] = case substring(@bitmap,25,1) & 4 when 4 then @c195 else [NEXTMOVT] end,
  [REMARKS2] = case substring(@bitmap,25,1) & 8 when 8 then @c196 else [REMARKS2] end,
  [CHANGEDATEFLAG] = case substring(@bitmap,25,1) & 16 when 16 then @c197 else [CHANGEDATEFLAG] end,
  [FASTTRACK] = case substring(@bitmap,25,1) & 32 when 32 then @c198 else [FASTTRACK] end,
  [OVERWRITTENFLAG] = case substring(@bitmap,25,1) & 64 when 64 then @c199 else [OVERWRITTENFLAG] end,
  [PAY_CURR] = case substring(@bitmap,25,1) & 128 when 128 then @c200 else [PAY_CURR] end,
  [PAY_CURR_RATE] = case substring(@bitmap,26,1) & 1 when 1 then @c201 else [PAY_CURR_RATE] end,
  [REGISTRATIONTIME] = case substring(@bitmap,26,1) & 2 when 2 then @c202 else [REGISTRATIONTIME] end,
  [ITEMSIRESERVEFLAG] = case substring(@bitmap,26,1) & 4 when 4 then @c203 else [ITEMSIRESERVEFLAG] end,
  [ACCUMULATIONAMOUNT] = case substring(@bitmap,26,1) & 8 when 8 then @c204 else [ACCUMULATIONAMOUNT] end,
  [ACCUMULATION_CURR] = case substring(@bitmap,26,1) & 16 when 16 then @c205 else [ACCUMULATION_CURR] end,
  [ACCUMULATION_CURR_RATE] = case substring(@bitmap,26,1) & 32 when 32 then @c206 else [ACCUMULATION_CURR_RATE] end,
  [AUTH_APPROVER] = case substring(@bitmap,26,1) & 64 when 64 then @c207 else [AUTH_APPROVER] end,
  [CLAIMPROCESSSTATUS] = case substring(@bitmap,26,1) & 128 when 128 then @c208 else [CLAIMPROCESSSTATUS] end   where [CLAIMNO] = @pkc1
  and [MVMTNO] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[MVMTNO] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_M_CMOVT]', @param2=@primarykey_text   End
end 
end 

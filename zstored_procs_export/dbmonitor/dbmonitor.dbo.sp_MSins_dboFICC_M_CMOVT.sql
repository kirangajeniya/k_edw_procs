-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboFICC_M_CMOVT

create procedure [sp_MSins_dboFICC_M_CMOVT]
    @c1 varchar(16),
    @c2 varchar(4),
    @c3 varchar(2),
    @c4 numeric(6,0),
    @c5 varchar(30),
    @c6 varchar(8),
    @c7 varchar(2),
    @c8 numeric(6,0),
    @c9 varchar(4),
    @c10 varchar(4),
    @c11 varchar(1),
    @c12 numeric(6,0),
    @c13 varchar(8),
    @c14 varchar(30),
    @c15 varchar(1000),
    @c16 varchar(30),
    @c17 numeric(21,6),
    @c18 numeric(21,6),
    @c19 numeric(21,6),
    @c20 numeric(21,6),
    @c21 numeric(21,6),
    @c22 numeric(21,6),
    @c23 numeric(21,6),
    @c24 numeric(21,6),
    @c25 numeric(21,6),
    @c26 numeric(21,6),
    @c27 numeric(21,6),
    @c28 numeric(21,6),
    @c29 numeric(21,6),
    @c30 numeric(21,6),
    @c31 numeric(21,6),
    @c32 numeric(21,6),
    @c33 numeric(21,6),
    @c34 numeric(21,6),
    @c35 numeric(21,6),
    @c36 numeric(21,6),
    @c37 numeric(21,6),
    @c38 numeric(21,6),
    @c39 numeric(21,6),
    @c40 numeric(21,6),
    @c41 numeric(21,6),
    @c42 numeric(21,6),
    @c43 numeric(21,6),
    @c44 numeric(21,6),
    @c45 numeric(21,6),
    @c46 numeric(21,6),
    @c47 numeric(21,6),
    @c48 numeric(21,6),
    @c49 numeric(21,6),
    @c50 numeric(21,6),
    @c51 numeric(21,6),
    @c52 numeric(21,6),
    @c53 numeric(21,6),
    @c54 numeric(21,6),
    @c55 numeric(21,6),
    @c56 numeric(21,6),
    @c57 numeric(21,6),
    @c58 numeric(21,6),
    @c59 numeric(21,6),
    @c60 numeric(21,6),
    @c61 numeric(21,6),
    @c62 numeric(21,6),
    @c63 numeric(21,6),
    @c64 numeric(21,6),
    @c65 numeric(21,6),
    @c66 numeric(21,6),
    @c67 numeric(21,6),
    @c68 numeric(21,6),
    @c69 numeric(21,6),
    @c70 numeric(21,6),
    @c71 numeric(21,6),
    @c72 numeric(21,6),
    @c73 numeric(21,6),
    @c74 numeric(21,6),
    @c75 numeric(21,6),
    @c76 numeric(21,6),
    @c77 numeric(21,6),
    @c78 numeric(21,6),
    @c79 numeric(21,6),
    @c80 numeric(21,6),
    @c81 numeric(21,6),
    @c82 numeric(21,6),
    @c83 numeric(21,6),
    @c84 numeric(21,6),
    @c85 numeric(21,6),
    @c86 numeric(21,6),
    @c87 numeric(21,6),
    @c88 numeric(21,6),
    @c89 numeric(21,6),
    @c90 numeric(21,6),
    @c91 numeric(21,6),
    @c92 numeric(21,6),
    @c93 numeric(21,6),
    @c94 numeric(21,6),
    @c95 numeric(21,6),
    @c96 numeric(21,6),
    @c97 numeric(21,6),
    @c98 numeric(21,6),
    @c99 numeric(21,6),
    @c100 numeric(21,6),
    @c101 numeric(21,6),
    @c102 numeric(21,6),
    @c103 numeric(21,6),
    @c104 numeric(21,6),
    @c105 numeric(21,6),
    @c106 numeric(21,6),
    @c107 numeric(21,6),
    @c108 numeric(21,6),
    @c109 numeric(21,6),
    @c110 numeric(21,6),
    @c111 numeric(21,6),
    @c112 numeric(21,6),
    @c113 numeric(21,6),
    @c114 numeric(21,6),
    @c115 numeric(21,6),
    @c116 numeric(21,6),
    @c117 numeric(21,6),
    @c118 numeric(21,6),
    @c119 numeric(21,6),
    @c120 numeric(21,6),
    @c121 numeric(21,6),
    @c122 numeric(21,6),
    @c123 numeric(21,6),
    @c124 numeric(21,6),
    @c125 numeric(21,6),
    @c126 numeric(21,6),
    @c127 numeric(21,6),
    @c128 numeric(21,6),
    @c129 numeric(21,6),
    @c130 numeric(21,6),
    @c131 numeric(21,6),
    @c132 numeric(21,6),
    @c133 numeric(21,6),
    @c134 numeric(21,6),
    @c135 numeric(21,6),
    @c136 numeric(21,6),
    @c137 numeric(21,6),
    @c138 numeric(21,6),
    @c139 numeric(21,6),
    @c140 numeric(21,6),
    @c141 numeric(21,6),
    @c142 numeric(21,6),
    @c143 numeric(21,6),
    @c144 numeric(21,6),
    @c145 numeric(21,6),
    @c146 numeric(21,6),
    @c147 numeric(21,6),
    @c148 numeric(21,6),
    @c149 numeric(21,6),
    @c150 numeric(21,6),
    @c151 numeric(21,6),
    @c152 numeric(21,6),
    @c153 numeric(21,6),
    @c154 numeric(21,6),
    @c155 numeric(21,6),
    @c156 numeric(21,6),
    @c157 numeric(21,6),
    @c158 numeric(21,6),
    @c159 numeric(21,6),
    @c160 numeric(21,6),
    @c161 numeric(21,6),
    @c162 numeric(21,6),
    @c163 numeric(21,6),
    @c164 numeric(21,6),
    @c165 numeric(21,6),
    @c166 numeric(21,6),
    @c167 numeric(21,6),
    @c168 numeric(21,6),
    @c169 numeric(21,6),
    @c170 numeric(21,6),
    @c171 numeric(21,6),
    @c172 numeric(21,6),
    @c173 numeric(21,6),
    @c174 numeric(21,6),
    @c175 numeric(21,6),
    @c176 numeric(21,6),
    @c177 numeric(21,6),
    @c178 numeric(21,6),
    @c179 numeric(21,6),
    @c180 numeric(21,6),
    @c181 varchar(8),
    @c182 varchar(30),
    @c183 varchar(4),
    @c184 varchar(1),
    @c185 varchar(1),
    @c186 varchar(30),
    @c187 numeric(6,0),
    @c188 varchar(16),
    @c189 varchar(10),
    @c190 varchar(4),
    @c191 numeric(14,6),
    @c192 varchar(4),
    @c193 numeric(14,6),
    @c194 varchar(4),
    @c195 varchar(2),
    @c196 varchar(1000),
    @c197 varchar(1),
    @c198 varchar(1),
    @c199 varchar(1),
    @c200 varchar(4),
    @c201 numeric(14,6),
    @c202 varchar(8),
    @c203 varchar(1),
    @c204 numeric(21,6),
    @c205 varchar(4),
    @c206 numeric(14,6),
    @c207 varchar(30),
    @c208 varchar(2)
as
begin  
 insert into [FGEN_SG].[FICC_M_CMOVT] (
  [CLAIMNO],
  [MVMTNO],
  [MVMTTYPE],
  [ENTRYDATE],
  [ENTRYOPERATOR],
  [ENTRYTIME],
  [STATUSCD],
  [MOVEMENTDATE],
  [LASTHEADERMOVEMENT],
  [REASONCD],
  [TREATYCLAIMEXTR],
  [CHANGEDATE],
  [CHANGETIME],
  [CHANGEBY],
  [REMARKS1],
  [RI_TEXT],
  [SALV_EST],
  [XOL_EST],
  [MV_OB_LOSS_ORG],
  [MV_OB_EXPENSE_ORG],
  [MV_OB_WITHOLD_ORG],
  [MV_OB_TAX_ORG],
  [MV_OB_CHARGES_ORG],
  [MV_OB_XOL_ORG],
  [MV_OB_LOSS_BASE],
  [MV_OB_EXPENSE_BASE],
  [MV_OB_WITHOLD_BASE],
  [MV_OB_TAX_BASE],
  [MV_OB_CHARGES_BASE],
  [MV_OB_XOL_BASE],
  [MV_OB_LOSS_PRM],
  [MV_OB_EXPENSE_PRM],
  [MV_OB_WITHOLD_PRM],
  [MV_OB_TAX_PRM],
  [MV_OB_CHARGES_PRM],
  [MV_OB_XOL_PRM],
  [MV_TR_LOSS_ORG],
  [MV_TR_EXPENSE_ORG],
  [MV_TR_WITHOLD_ORG],
  [MV_TR_TAX_ORG],
  [MV_TR_CHARGES_ORG],
  [MV_TR_XOL_ORG],
  [MV_TR_LOSS_BASE],
  [MV_TR_EXPENSE_BASE],
  [MV_TR_WITHOLD_BASE],
  [MV_TR_TAX_BASE],
  [MV_TR_CHARGES_BASE],
  [MV_TR_XOL_BASE],
  [MV_TR_LOSS_PRM],
  [MV_TR_EXPENSE_PRM],
  [MV_TR_WITHOLD_PRM],
  [MV_TR_TAX_PRM],
  [MV_TR_CHARGES_PRM],
  [MV_TR_XOL_PRM],
  [MV_PD_LOSS_ORG],
  [MV_PD_EXPENSE_ORG],
  [MV_PD_WITHOLD_ORG],
  [MV_PD_TAX_ORG],
  [MV_PD_CHARGES_ORG],
  [MV_PD_XOL_ORG],
  [MV_PD_LOSS_BASE],
  [MV_PD_EXPENSE_BASE],
  [MV_PD_WITHOLD_BASE],
  [MV_PD_TAX_BASE],
  [MV_PD_CHARGES_BASE],
  [MV_PD_XOL_BASE],
  [MV_PD_LOSS_PRM],
  [MV_PD_EXPENSE_PRM],
  [MV_PD_WITHOLD_PRM],
  [MV_PD_TAX_PRM],
  [MV_PD_CHARGES_PRM],
  [MV_PD_XOL_PRM],
  [OUR_MV_OB_LOSS_ORG],
  [OUR_MV_OB_EXPENSE_ORG],
  [OUR_MV_OB_WITHOLD_ORG],
  [OUR_MV_OB_TAX_ORG],
  [OUR_MV_OB_CHARGES_ORG],
  [OUR_MV_OB_XOL_ORG],
  [OUR_MV_OB_LOSS_BASE],
  [OUR_MV_OB_EXPENSE_BASE],
  [OUR_MV_OB_WITHOLD_BASE],
  [OUR_MV_OB_TAX_BASE],
  [OUR_MV_OB_CHARGES_BASE],
  [OUR_MV_OB_XOL_BASE],
  [OUR_MV_OB_LOSS_PRM],
  [OUR_MV_OB_EXPENSE_PRM],
  [OUR_MV_OB_WITHOLD_PRM],
  [OUR_MV_OB_TAX_PRM],
  [OUR_MV_OB_CHARGES_PRM],
  [OUR_MV_OB_XOL_PRM],
  [OUR_MV_TR_LOSS_ORG],
  [OUR_MV_TR_EXPENSE_ORG],
  [OUR_MV_TR_WITHOLD_ORG],
  [OUR_MV_TR_TAX_ORG],
  [OUR_MV_TR_CHARGES_ORG],
  [OUR_MV_TR_XOL_ORG],
  [OUR_MV_TR_LOSS_BASE],
  [OUR_MV_TR_EXPENSE_BASE],
  [OUR_MV_TR_WITHOLD_BASE],
  [OUR_MV_TR_TAX_BASE],
  [OUR_MV_TR_CHARGES_BASE],
  [OUR_MV_TR_XOL_BASE],
  [OUR_MV_TR_LOSS_PRM],
  [OUR_MV_TR_EXPENSE_PRM],
  [OUR_MV_TR_WITHOLD_PRM],
  [OUR_MV_TR_TAX_PRM],
  [OUR_MV_TR_CHARGES_PRM],
  [OUR_MV_TR_XOL_PRM],
  [OUR_MV_PD_LOSS_ORG],
  [OUR_MV_PD_EXPENSE_ORG],
  [OUR_MV_PD_WITHOLD_ORG],
  [OUR_MV_PD_TAX_ORG],
  [OUR_MV_PD_CHARGES_ORG],
  [OUR_MV_PD_XOL_ORG],
  [OUR_MV_PD_LOSS_BASE],
  [OUR_MV_PD_EXPENSE_BASE],
  [OUR_MV_PD_WITHOLD_BASE],
  [OUR_MV_PD_TAX_BASE],
  [OUR_MV_PD_CHARGES_BASE],
  [OUR_MV_PD_XOL_BASE],
  [OUR_MV_PD_LOSS_PRM],
  [OUR_MV_PD_EXPENSE_PRM],
  [OUR_MV_PD_WITHOLD_PRM],
  [OUR_MV_PD_TAX_PRM],
  [OUR_MV_PD_CHARGES_PRM],
  [OUR_MV_PD_XOL_PRM],
  [MV_RI_OB_LOSS_ORG],
  [MV_RI_OB_EXPENSE_ORG],
  [MV_RI_OB_WITHOLD_ORG],
  [MV_RI_OB_TAX_ORG],
  [MV_RI_OB_CHARGES_ORG],
  [MV_RI_OB_XOL_ORG],
  [MV_RI_OB_LOSS_BASE],
  [MV_RI_OB_EXPENSE_BASE],
  [MV_RI_OB_WITHOLD_BASE],
  [MV_RI_OB_TAX_BASE],
  [MV_RI_OB_CHARGES_BASE],
  [MV_RI_OB_XOL_BASE],
  [MV_RI_OB_LOSS_PRM],
  [MV_RI_OB_EXPENSE_PRM],
  [MV_RI_OB_WITHOLD_PRM],
  [MV_RI_OB_TAX_PRM],
  [MV_RI_OB_CHARGES_PRM],
  [MV_RI_OB_XOL_PRM],
  [MV_RI_TR_LOSS_ORG],
  [MV_RI_TR_EXPENSE_ORG],
  [MV_RI_TR_WITHOLD_ORG],
  [MV_RI_TR_TAX_ORG],
  [MV_RI_TR_CHARGES_ORG],
  [MV_RI_TR_XOL_ORG],
  [MV_RI_TR_LOSS_BASE],
  [MV_RI_TR_EXPENSE_BASE],
  [MV_RI_TR_WITHOLD_BASE],
  [MV_RI_TR_TAX_BASE],
  [MV_RI_TR_CHARGES_BASE],
  [MV_RI_TR_XOL_BASE],
  [MV_RI_TR_LOSS_PRM],
  [MV_RI_TR_EXPENSE_PRM],
  [MV_RI_TR_WITHOLD_PRM],
  [MV_RI_TR_TAX_PRM],
  [MV_RI_TR_CHARGES_PRM],
  [MV_RI_TR_XOL_PRM],
  [MV_RI_PD_LOSS_ORG],
  [MV_RI_PD_EXPENSE_ORG],
  [MV_RI_PD_WITHOLD_ORG],
  [MV_RI_PD_TAX_ORG],
  [MV_RI_PD_CHARGES_ORG],
  [MV_RI_PD_XOL_ORG],
  [MV_RI_PD_LOSS_BASE],
  [MV_RI_PD_EXPENSE_BASE],
  [MV_RI_PD_WITHOLD_BASE],
  [MV_RI_PD_TAX_BASE],
  [MV_RI_PD_CHARGES_BASE],
  [MV_RI_PD_XOL_BASE],
  [MV_RI_PD_LOSS_PRM],
  [MV_RI_PD_EXPENSE_PRM],
  [MV_RI_PD_WITHOLD_PRM],
  [MV_RI_PD_TAX_PRM],
  [MV_RI_PD_CHARGES_PRM],
  [MV_RI_PD_XOL_PRM],
  [ENTRY_TERM],
  [IADES_REASON],
  [LAST_RI_MVMT],
  [TTY_CLM_EXT],
  [CORR],
  [RITEXT],
  [REGISTRATIONDATE],
  [AUTHID],
  [AUTHSTATUS],
  [XOL_CURR],
  [XOL_CURR_RATE],
  [SAL_CURR],
  [SAL_CURR_RATE],
  [SUBMOVTTYPE],
  [NEXTMOVT],
  [REMARKS2],
  [CHANGEDATEFLAG],
  [FASTTRACK],
  [OVERWRITTENFLAG],
  [PAY_CURR],
  [PAY_CURR_RATE],
  [REGISTRATIONTIME],
  [ITEMSIRESERVEFLAG],
  [ACCUMULATIONAMOUNT],
  [ACCUMULATION_CURR],
  [ACCUMULATION_CURR_RATE],
  [AUTH_APPROVER],
  [CLAIMPROCESSSTATUS]
 ) values (
  @c1,
  @c2,
  @c3,
  @c4,
  @c5,
  @c6,
  @c7,
  @c8,
  @c9,
  @c10,
  @c11,
  @c12,
  @c13,
  @c14,
  @c15,
  @c16,
  @c17,
  @c18,
  @c19,
  @c20,
  @c21,
  @c22,
  @c23,
  @c24,
  @c25,
  @c26,
  @c27,
  @c28,
  @c29,
  @c30,
  @c31,
  @c32,
  @c33,
  @c34,
  @c35,
  @c36,
  @c37,
  @c38,
  @c39,
  @c40,
  @c41,
  @c42,
  @c43,
  @c44,
  @c45,
  @c46,
  @c47,
  @c48,
  @c49,
  @c50,
  @c51,
  @c52,
  @c53,
  @c54,
  @c55,
  @c56,
  @c57,
  @c58,
  @c59,
  @c60,
  @c61,
  @c62,
  @c63,
  @c64,
  @c65,
  @c66,
  @c67,
  @c68,
  @c69,
  @c70,
  @c71,
  @c72,
  @c73,
  @c74,
  @c75,
  @c76,
  @c77,
  @c78,
  @c79,
  @c80,
  @c81,
  @c82,
  @c83,
  @c84,
  @c85,
  @c86,
  @c87,
  @c88,
  @c89,
  @c90,
  @c91,
  @c92,
  @c93,
  @c94,
  @c95,
  @c96,
  @c97,
  @c98,
  @c99,
  @c100,
  @c101,
  @c102,
  @c103,
  @c104,
  @c105,
  @c106,
  @c107,
  @c108,
  @c109,
  @c110,
  @c111,
  @c112,
  @c113,
  @c114,
  @c115,
  @c116,
  @c117,
  @c118,
  @c119,
  @c120,
  @c121,
  @c122,
  @c123,
  @c124,
  @c125,
  @c126,
  @c127,
  @c128,
  @c129,
  @c130,
  @c131,
  @c132,
  @c133,
  @c134,
  @c135,
  @c136,
  @c137,
  @c138,
  @c139,
  @c140,
  @c141,
  @c142,
  @c143,
  @c144,
  @c145,
  @c146,
  @c147,
  @c148,
  @c149,
  @c150,
  @c151,
  @c152,
  @c153,
  @c154,
  @c155,
  @c156,
  @c157,
  @c158,
  @c159,
  @c160,
  @c161,
  @c162,
  @c163,
  @c164,
  @c165,
  @c166,
  @c167,
  @c168,
  @c169,
  @c170,
  @c171,
  @c172,
  @c173,
  @c174,
  @c175,
  @c176,
  @c177,
  @c178,
  @c179,
  @c180,
  @c181,
  @c182,
  @c183,
  @c184,
  @c185,
  @c186,
  @c187,
  @c188,
  @c189,
  @c190,
  @c191,
  @c192,
  @c193,
  @c194,
  @c195,
  @c196,
  @c197,
  @c198,
  @c199,
  @c200,
  @c201,
  @c202,
  @c203,
  @c204,
  @c205,
  @c206,
  @c207,
  @c208 ) 
end  

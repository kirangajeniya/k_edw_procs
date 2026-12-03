-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboFICC_S_CAMMT

create procedure [sp_MSins_dboFICC_S_CAMMT]
    @c1 varchar(16),
    @c2 numeric(21,6),
    @c3 numeric(21,6),
    @c4 numeric(21,6),
    @c5 numeric(21,6),
    @c6 numeric(21,6),
    @c7 numeric(21,6),
    @c8 numeric(21,6),
    @c9 numeric(21,6),
    @c10 numeric(21,6),
    @c11 numeric(21,6),
    @c12 numeric(21,6),
    @c13 numeric(21,6),
    @c14 numeric(21,6),
    @c15 numeric(21,6),
    @c16 numeric(21,6),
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
    @c112 numeric(21,6)
as
begin  
 insert into [FGEN_SG].[FICC_S_CAMMT] (
  [CLAIMNO],
  [OS_LOSS_ORG],
  [OS_EXPENSE_ORG],
  [OS_WITHOLD_ORG],
  [OS_TAX_ORG],
  [OS_CHARGES_ORG],
  [OS_XOL_ORG],
  [OS_LOSS_BASE],
  [OS_EXPENSE_BASE],
  [OS_WITHOLD_BASE],
  [OS_TAX_BASE],
  [OS_CHARGES_BASE],
  [OS_XOL_BASE],
  [OS_LOSS_PRM],
  [OS_EXPENSE_PRM],
  [OS_WITHOLD_PRM],
  [OS_TAX_PRM],
  [OS_CHARGES_PRM],
  [OS_XOL_PRM],
  [OUR_OS_LOSS_ORG],
  [OUR_OS_EXPENSE_ORG],
  [OUR_OS_WITHOLD_ORG],
  [OUR_OS_TAX_ORG],
  [OUR_OS_CHARGES_ORG],
  [OUR_OS_XOL_ORG],
  [OUR_OS_LOSS_BASE],
  [OUR_OS_EXPENSE_BASE],
  [OUR_OS_WITHOLD_BASE],
  [OUR_OS_TAX_BASE],
  [OUR_OS_CHARGES_BASE],
  [OUR_OS_XOL_BASE],
  [OUR_OS_LOSS_PRM],
  [OUR_OS_EXPENSE_PRM],
  [OUR_OS_WITHOLD_PRM],
  [OUR_OS_TAX_PRM],
  [OUR_OS_CHARGES_PRM],
  [OUR_OS_XOL_PRM],
  [PD_LOSS_ORG],
  [PD_EXPENSE_ORG],
  [PD_WITHOLD_ORG],
  [PD_TAX_ORG],
  [PD_CHARGES_ORG],
  [PD_XOL_ORG],
  [PD_LOSS_BASE],
  [PD_EXPENSE_BASE],
  [PD_WITHOLD_BASE],
  [PD_TAX_BASE],
  [PD_CHARGES_BASE],
  [PD_XOL_BASE],
  [PD_LOSS_PRM],
  [PD_EXPENSE_PRM],
  [PD_WITHOLD_PRM],
  [PD_TAX_PRM],
  [PD_CHARGES_PRM],
  [PD_XOL_PRM],
  [OUR_PD_LOSS_ORG],
  [OUR_PD_EXPENSE_ORG],
  [OUR_PD_WITHOLD_ORG],
  [OUR_PD_TAX_ORG],
  [OUR_PD_CHARGES_ORG],
  [OUR_PD_XOL_ORG],
  [OUR_PD_LOSS_BASE],
  [OUR_PD_EXPENSE_BASE],
  [OUR_PD_WITHOLD_BASE],
  [OUR_PD_TAX_BASE],
  [OUR_PD_CHARGES_BASE],
  [OUR_PD_XOL_BASE],
  [OUR_PD_LOSS_PRM],
  [OUR_PD_EXPENSE_PRM],
  [OUR_PD_WITHOLD_PRM],
  [OUR_PD_TAX_PRM],
  [OUR_PD_CHARGES_PRM],
  [OUR_PD_XOL_PRM],
  [RI_OS_LOSS_ORG],
  [RI_OS_EXPENSE_ORG],
  [RI_OS_WITHOLD_ORG],
  [RI_OS_TAX_ORG],
  [RI_OS_CHARGES_ORG],
  [RI_OS_XOL_ORG],
  [RI_OS_LOSS_BASE],
  [RI_OS_EXPENSE_BASE],
  [RI_OS_WITHOLD_BASE],
  [RI_OS_TAX_BASE],
  [RI_OS_CHARGES_BASE],
  [RI_OS_XOL_BASE],
  [RI_OS_LOSS_PRM],
  [RI_OS_EXPENSE_PRM],
  [RI_OS_WITHOLD_PRM],
  [RI_OS_TAX_PRM],
  [RI_OS_CHARGES_PRM],
  [RI_OS_XOL_PRM],
  [RI_PD_LOSS_ORG],
  [RI_PD_EXPENSE_ORG],
  [RI_PD_WITHOLD_ORG],
  [RI_PD_TAX_ORG],
  [RI_PD_CHARGES_ORG],
  [RI_PD_XOL_ORG],
  [RI_PD_LOSS_BASE],
  [RI_PD_EXPENSE_BASE],
  [RI_PD_WITHOLD_BASE],
  [RI_PD_TAX_BASE],
  [RI_PD_CHARGES_BASE],
  [RI_PD_XOL_BASE],
  [RI_PD_LOSS_PRM],
  [RI_PD_EXPENSE_PRM],
  [RI_PD_WITHOLD_PRM],
  [RI_PD_TAX_PRM],
  [RI_PD_CHARGES_PRM],
  [RI_PD_XOL_PRM],
  [TOT_SALV_EST],
  [TOT_XOL_OS],
  [TOT_XOL_PD]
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
  @c112 ) 
end  

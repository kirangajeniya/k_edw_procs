-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMPL1A

create procedure [sp_MSupd_dboIUMPL1A]
  @c1 varchar(16) = NULL,
  @c2 varchar(3) = NULL,
  @c3 varchar(1) = NULL,
  @c4 varchar(2) = NULL,
  @c5 varchar(4) = NULL,
  @c6 varchar(12) = NULL,
  @c7 varchar(12) = NULL,
  @c8 varchar(90) = NULL,
  @c9 varchar(20) = NULL,
  @c10 varchar(90) = NULL,
  @c11 varchar(90) = NULL,
  @c12 varchar(90) = NULL,
  @c13 varchar(1) = NULL,
  @c14 varchar(2) = NULL,
  @c15 varchar(20) = NULL,
  @c16 varchar(2) = NULL,
  @c17 varchar(8) = NULL,
  @c18 numeric(6,0) = NULL,
  @c19 numeric(6,0) = NULL,
  @c20 numeric(6,0) = NULL,
  @c21 numeric(6,0) = NULL,
  @c22 varchar(4) = NULL,
  @c23 numeric(12,6) = NULL,
  @c24 numeric(12,6) = NULL,
  @c25 varchar(2) = NULL,
  @c26 varchar(2) = NULL,
  @c27 varchar(4) = NULL,
  @c28 numeric(12,6) = NULL,
  @c29 numeric(12,6) = NULL,
  @c30 varchar(2) = NULL,
  @c31 varchar(2) = NULL,
  @c32 varchar(2) = NULL,
  @c33 varchar(1) = NULL,
  @c34 varchar(2) = NULL,
  @c35 varchar(4) = NULL,
  @c36 varchar(20) = NULL,
  @c37 varchar(20) = NULL,
  @c38 varchar(1) = NULL,
  @c39 varchar(1) = NULL,
  @c40 numeric(10,7) = NULL,
  @c41 varchar(1) = NULL,
  @c42 varchar(1) = NULL,
  @c43 numeric(2,0) = NULL,
  @c44 varchar(1) = NULL,
  @c45 numeric(2,0) = NULL,
  @c46 numeric(1,0) = NULL,
  @c47 varchar(1) = NULL,
  @c48 varchar(1) = NULL,
  @c49 varchar(1) = NULL,
  @c50 varchar(4) = NULL,
  @c51 numeric(6,0) = NULL,
  @c52 varchar(1) = NULL,
  @c53 varchar(1) = NULL,
  @c54 varchar(1) = NULL,
  @c55 varchar(1) = NULL,
  @c56 varchar(3) = NULL,
  @c57 varchar(1) = NULL,
  @c58 varchar(1) = NULL,
  @c59 varchar(4) = NULL,
  @c60 varchar(1) = NULL,
  @c61 varchar(1) = NULL,
  @c62 varchar(4) = NULL,
  @c63 varchar(40) = NULL,
  @c64 varchar(40) = NULL,
  @c65 varchar(40) = NULL,
  @c66 varchar(40) = NULL,
  @c67 varchar(40) = NULL,
  @c68 varchar(4) = NULL,
  @c69 varchar(4) = NULL,
  @c70 varchar(4) = NULL,
  @c71 varchar(90) = NULL,
  @c72 varchar(90) = NULL,
  @c73 varchar(90) = NULL,
  @c74 varchar(90) = NULL,
  @c75 varchar(90) = NULL,
  @c76 varchar(12) = NULL,
  @c77 varchar(12) = NULL,
  @c78 varchar(12) = NULL,
  @c79 varchar(12) = NULL,
  @c80 varchar(12) = NULL,
  @c81 varchar(1) = NULL,
  @c82 varchar(8) = NULL,
  @c83 varchar(30) = NULL,
  @c84 varchar(8) = NULL,
  @c85 varchar(8) = NULL,
  @c86 numeric(6,0) = NULL,
  @c87 numeric(6,0) = NULL,
  @c88 varchar(1) = NULL,
  @c89 varchar(12) = NULL,
  @c90 varchar(50) = NULL,
  @c91 varchar(30) = NULL,
  @c92 varchar(4) = NULL,
  @c93 varchar(30) = NULL,
  @c94 varchar(1) = NULL,
  @c95 varchar(1) = NULL,
  @c96 numeric(21,6) = NULL,
  @c97 numeric(11,8) = NULL,
  @c98 varchar(1) = NULL,
  @c99 varchar(20) = NULL,
  @c100 varchar(30) = NULL,
  @c101 varchar(1) = NULL,
  @c102 varchar(1) = NULL,
  @c103 varchar(1) = NULL,
  @c104 varchar(6) = NULL,
  @c105 varchar(16) = NULL,
  @c106 varchar(20) = NULL,
  @c107 varchar(10) = NULL,
  @c108 numeric(6,0) = NULL,
  @c109 varchar(4) = NULL,
  @c110 numeric(21,6) = NULL,
  @c111 numeric(10,7) = NULL,
  @c112 varchar(12) = NULL,
  @c113 varchar(2) = NULL,
  @c114 numeric(21,6) = NULL,
  @c115 varchar(20) = NULL,
  @c116 varchar(20) = NULL,
  @c117 numeric(12,0) = NULL,
  @c118 numeric(2,0) = NULL,
  @c119 varchar(1) = NULL,
  @c120 varchar(1) = NULL,
  @c121 varchar(2) = NULL,
  @c122 varchar(1) = NULL,
  @c123 varchar(1) = NULL,
  @c124 numeric(10,7) = NULL,
  @c125 varchar(1) = NULL,
  @c126 varchar(4) = NULL,
  @c127 varchar(12) = NULL,
  @c128 numeric(10,7) = NULL,
  @c129 varchar(4) = NULL,
  @c130 varchar(2) = NULL,
  @c131 varchar(8) = NULL,
  @c132 varchar(2) = NULL,
  @c133 varchar(2) = NULL,
  @c134 numeric(21,6) = NULL,
  @c135 numeric(21,6) = NULL,
  @c136 varchar(1) = NULL,
  @c137 varchar(12) = NULL,
  @c138 varchar(12) = NULL,
  @c139 varchar(30) = NULL,
  @c140 varchar(4) = NULL,
  @c141 varchar(12) = NULL,
  @c142 numeric(6,0) = NULL,
  @c143 numeric(6,0) = NULL,
  @c144 numeric(6,0) = NULL,
  @c145 numeric(6,0) = NULL,
  @c146 numeric(6,0) = NULL,
  @c147 numeric(6,0) = NULL,
  @c148 numeric(6,0) = NULL,
  @c149 numeric(6,0) = NULL,
  @c150 numeric(6,0) = NULL,
  @c151 numeric(6,0) = NULL,
  @c152 numeric(6,0) = NULL,
  @c153 numeric(6,0) = NULL,
  @c154 numeric(11,7) = NULL,
  @c155 numeric(11,7) = NULL,
  @c156 numeric(11,7) = NULL,
  @c157 numeric(11,7) = NULL,
  @c158 numeric(11,7) = NULL,
  @c159 numeric(11,7) = NULL,
  @c160 numeric(11,7) = NULL,
  @c161 numeric(11,7) = NULL,
  @c162 numeric(11,7) = NULL,
  @c163 numeric(11,7) = NULL,
  @c164 numeric(11,7) = NULL,
  @c165 numeric(11,7) = NULL,
  @c166 varchar(4) = NULL,
  @c167 varchar(3) = NULL,
  @c168 varchar(4) = NULL,
  @c169 varchar(1) = NULL,
  @c170 varchar(15) = NULL,
  @c171 numeric(5,0) = NULL,
  @c172 numeric(21,6) = NULL,
  @c173 numeric(21,6) = NULL,
  @c174 numeric(21,6) = NULL,
  @c175 numeric(21,6) = NULL,
  @c176 numeric(21,6) = NULL,
  @c177 numeric(21,6) = NULL,
  @c178 varchar(10) = NULL,
  @c179 varchar(10) = NULL,
  @c180 varchar(1) = NULL,
  @c181 varchar(1) = NULL,
  @c182 numeric(10,0) = NULL,
  @c183 varchar(1) = NULL,
  @c184 numeric(6,0) = NULL,
  @c185 varchar(6) = NULL,
  @c186 varchar(6) = NULL,
  @c187 varchar(6) = NULL,
  @c188 varchar(1) = NULL,
  @c189 numeric(2,0) = NULL,
  @c190 varchar(30) = NULL,
  @c191 numeric(6,0) = NULL,
  @c192 varchar(6) = NULL,
  @c193 varchar(1) = NULL,
  @c194 varchar(6) = NULL,
  @c195 varchar(1) = NULL,
  @c196 varchar(20) = NULL,
  @c197 varchar(1) = NULL,
  @c198 numeric(10,0) = NULL,
  @c199 varchar(4) = NULL,
  @c200 varchar(4) = NULL,
  @c201 numeric(6,0) = NULL,
  @c202 numeric(6,0) = NULL,
  @c203 numeric(2,0) = NULL,
  @c204 varchar(4) = NULL,
  @c205 varchar(4) = NULL,
  @c206 varchar(4) = NULL,
  @c207 varchar(6) = NULL,
  @c208 varchar(4) = NULL,
  @c209 varchar(1) = NULL,
  @c210 varchar(1) = NULL,
  @c211 varchar(1) = NULL,
  @c212 varchar(3) = NULL,
  @c213 varchar(1) = NULL,
  @c214 numeric(21,6) = NULL,
  @c215 numeric(21,6) = NULL,
  @c216 numeric(21,6) = NULL,
  @c217 numeric(21,6) = NULL,
  @c218 numeric(21,6) = NULL,
  @c219 numeric(21,6) = NULL,
  @c220 numeric(21,6) = NULL,
  @c221 numeric(21,6) = NULL,
  @c222 numeric(21,6) = NULL,
  @c223 numeric(21,6) = NULL,
  @c224 numeric(21,6) = NULL,
  @c225 varchar(10) = NULL,
  @c226 varchar(3) = NULL,
  @c227 varchar(3) = NULL,
  @c228 varchar(1) = NULL,
  @c229 varchar(1) = NULL,
  @c230 numeric(5,0) = NULL,
  @c231 numeric(1,0) = NULL,
  @c232 numeric(4,0) = NULL,
  @c233 varchar(12) = NULL,
  @c234 varchar(255) = NULL,
  @c235 varchar(1) = NULL,
  @c236 varchar(500) = NULL,
  @c237 varchar(500) = NULL,
  @c238 varchar(500) = NULL,
  @c239 varchar(500) = NULL,
  @c240 varchar(500) = NULL,
  @c241 char(1) = NULL,
  @c242 char(1) = NULL,
  @c243 char(1) = NULL,
  @c244 numeric(5,0) = NULL,
  @c245 varchar(1) = NULL,
  @c246 datetime2(0) = NULL,
  @c247 datetime2(0) = NULL,
  @c248 varchar(15) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(3) = NULL,
  @bitmap binary(31)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[IUMPL1A] set
  [IUWP1_POL_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IUWP1_POL_NO] end,
  [IUWP1_POL_ENDT_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWP1_POL_ENDT_NO] end,
  [IUWP1_CAT_CD] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP1_CAT_CD] end,
  [IUWP1_BR_CD] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP1_BR_CD] end,
  [IUWP1_PRD_CD] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP1_PRD_CD] end,
  [IUWP1_ACC_CD] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP1_ACC_CD] end,
  [IUWP1_CLI_CD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP1_CLI_CD] end,
  [IUWP1_NM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP1_NM] end,
  [IUWP1_TTL] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP1_TTL] end,
  [IUWP1_CLI_ADDR_1] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP1_CLI_ADDR_1] end,
  [IUWP1_CLI_ADDR_2] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP1_CLI_ADDR_2] end,
  [IUWP1_CLI_ADDR_3] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP1_CLI_ADDR_3] end,
  [IUWP1_NEW_RN_IND] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP1_NEW_RN_IND] end,
  [IUWP1_RN_CD] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP1_RN_CD] end,
  [IUWP1_OLD_POL_NO] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP1_OLD_POL_NO] end,
  [IUWP1_TERM] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP1_TERM] end,
  [IUWP1_ST_TAB_CD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWP1_ST_TAB_CD] end,
  [IUWP1_ICP_DT] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWP1_ICP_DT] end,
  [IUWP1_EXP_DT] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP1_EXP_DT] end,
  [IUWP1_ISS_DT] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP1_ISS_DT] end,
  [IUWP1_ACC_DT] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP1_ACC_DT] end,
  [IUWP1_SI_CUR] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP1_SI_CUR] end,
  [IUWP1_SI_CUR_RT_HM] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IUWP1_SI_CUR_RT_HM] end,
  [IUWP1_SI_CUR_RT_ALT] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWP1_SI_CUR_RT_ALT] end,
  [IUWP1_SI_FAC_HM] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWP1_SI_FAC_HM] end,
  [IUWP1_SI_FAC_ALT] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWP1_SI_FAC_ALT] end,
  [IUWP1_PRM_CUR] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWP1_PRM_CUR] end,
  [IUWP1_PRM_CUR_RT_HM] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWP1_PRM_CUR_RT_HM] end,
  [IUWP1_PRM_CUR_RT_ALT] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWP1_PRM_CUR_RT_ALT] end,
  [IUWP1_PRM_FAC_HM] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWP1_PRM_FAC_HM] end,
  [IUWP1_PRM_FAC_ALT] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWP1_PRM_FAC_ALT] end,
  [IUWP1_ENDT_CD] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWP1_ENDT_CD] end,
  [IUWP1_POL_NO_GEN_ID] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWP1_POL_NO_GEN_ID] end,
  [IUWP1_POL_SER] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWP1_POL_SER] end,
  [IUWP1_RSK_CAT] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IUWP1_RSK_CAT] end,
  [IUWP1_ENQ_KEY_1] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IUWP1_ENQ_KEY_1] end,
  [IUWP1_ENQ_KEY_2] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWP1_ENQ_KEY_2] end,
  [IUWP1_COINS_TP] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWP1_COINS_TP] end,
  [IUWP1_COINS_DET] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IUWP1_COINS_DET] end,
  [IUWP1_COINS_SHARE] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IUWP1_COINS_SHARE] end,
  [IUWP1_DR_NOTE_ISS] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IUWP1_DR_NOTE_ISS] end,
  [IUWP1_DR_NOTE_BAS] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IUWP1_DR_NOTE_BAS] end,
  [IUWP1_NO_INST] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IUWP1_NO_INST] end,
  [IUWP1_INST_OPT] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IUWP1_INST_OPT] end,
  [IUWP1_ENDT_EX_FOLLOW] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IUWP1_ENDT_EX_FOLLOW] end,
  [IUWP1_ENDT_IN_FOLLOW] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IUWP1_ENDT_IN_FOLLOW] end,
  [IUWP1_PRT_OPT] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IUWP1_PRT_OPT] end,
  [IUWP1_RI_IND] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IUWP1_RI_IND] end,
  [IUWP1_DT_OVR] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IUWP1_DT_OVR] end,
  [IUWP1_PRD_CL_GP] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IUWP1_PRD_CL_GP] end,
  [IUWP1_EFF_DT] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IUWP1_EFF_DT] end,
  [IUWP1_FILLER_1] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IUWP1_FILLER_1] end,
  [IUWP1_FILLER_2] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IUWP1_FILLER_2] end,
  [IUWP1_FILLER_3] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IUWP1_FILLER_3] end,
  [IUWP1_FILLER_4] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IUWP1_FILLER_4] end,
  [IUWP1_FILLER_5] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IUWP1_FILLER_5] end,
  [IUWP1_FILLER_6] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IUWP1_FILLER_6] end,
  [IUWP1_FILLER_7] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IUWP1_FILLER_7] end,
  [IUWP1_FILLER_8] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IUWP1_FILLER_8] end,
  [IUWP1_FILLER_9] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [IUWP1_FILLER_9] end,
  [IUWP1_FILLER_10] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [IUWP1_FILLER_10] end,
  [IUWP1_FILLER_11] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [IUWP1_FILLER_11] end,
  [IUWP1_ADDL_CLI_NM_1] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [IUWP1_ADDL_CLI_NM_1] end,
  [IUWP1_ADDL_CLI_NM_2] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IUWP1_ADDL_CLI_NM_2] end,
  [IUWP1_CLI_ADDR_4] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [IUWP1_CLI_ADDR_4] end,
  [IUWP1_CLI_ADDR_5] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [IUWP1_CLI_ADDR_5] end,
  [IUWP1_CLI_ADDR_6] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [IUWP1_CLI_ADDR_6] end,
  [IUWP1_TERR] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [IUWP1_TERR] end,
  [IUWP1_DOM] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IUWP1_DOM] end,
  [IUWP1_BUS_TP] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [IUWP1_BUS_TP] end,
  [IUWP1_OTH_INT_PTY_1] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [IUWP1_OTH_INT_PTY_1] end,
  [IUWP1_OTH_INT_PTY_2] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [IUWP1_OTH_INT_PTY_2] end,
  [IUWP1_OTH_INT_PTY_3] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [IUWP1_OTH_INT_PTY_3] end,
  [IUWP1_OTH_INT_PTY_4] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [IUWP1_OTH_INT_PTY_4] end,
  [IUWP1_OTH_INT_PTY_5] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [IUWP1_OTH_INT_PTY_5] end,
  [IUWP1_OTH_INT_PTY_CD1] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [IUWP1_OTH_INT_PTY_CD1] end,
  [IUWP1_OTH_INT_PTY_CD2] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [IUWP1_OTH_INT_PTY_CD2] end,
  [IUWP1_OTH_INT_PTY_CD3] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [IUWP1_OTH_INT_PTY_CD3] end,
  [IUWP1_OTH_INT_PTY_CD4] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [IUWP1_OTH_INT_PTY_CD4] end,
  [IUWP1_OTH_INT_PTY_CD5] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [IUWP1_OTH_INT_PTY_CD5] end,
  [IUWP1_EXTN_IND] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [IUWP1_EXTN_IND] end,
  [IUWP1_WK_TRM_ID] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [IUWP1_WK_TRM_ID] end,
  [IUWP1_ENT_ID] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [IUWP1_ENT_ID] end,
  [IUWP1_ENT_TRM_ID] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [IUWP1_ENT_TRM_ID] end,
  [IUWP1_ENT_FNC_ID] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [IUWP1_ENT_FNC_ID] end,
  [IUWP1_ENT_DT] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [IUWP1_ENT_DT] end,
  [IUWP1_ENT_TM] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [IUWP1_ENT_TM] end,
  [IUWP1_ENT_MOD] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [IUWP1_ENT_MOD] end,
  [IUWP1_ORACC_CD] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [IUWP1_ORACC_CD] end,
  [IUWP1_ACC_REF_NO] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [IUWP1_ACC_REF_NO] end,
  [IUWP1_CLI_REF_NO] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [IUWP1_CLI_REF_NO] end,
  [IUWP1_INSTL_MODE] = case substring(@bitmap,12,1) & 8 when 8 then @c92 else [IUWP1_INSTL_MODE] end,
  [IUWP1_POL_ENDT_TXT] = case substring(@bitmap,12,1) & 16 when 16 then @c93 else [IUWP1_POL_ENDT_TXT] end,
  [IUWP1_RI_MTHD] = case substring(@bitmap,12,1) & 32 when 32 then @c94 else [IUWP1_RI_MTHD] end,
  [IUWP1_RI_LVL] = case substring(@bitmap,12,1) & 64 when 64 then @c95 else [IUWP1_RI_LVL] end,
  [IUWP1_RI_RETN] = case substring(@bitmap,12,1) & 128 when 128 then @c96 else [IUWP1_RI_RETN] end,
  [IUWP1_RI_RETN_PER] = case substring(@bitmap,13,1) & 1 when 1 then @c97 else [IUWP1_RI_RETN_PER] end,
  [IUWP1_POL_CREF_TYPE] = case substring(@bitmap,13,1) & 2 when 2 then @c98 else [IUWP1_POL_CREF_TYPE] end,
  [IUWP1_POL_CREF_NO] = case substring(@bitmap,13,1) & 4 when 4 then @c99 else [IUWP1_POL_CREF_NO] end,
  [IUWP1_POL_WARR] = case substring(@bitmap,13,1) & 8 when 8 then @c100 else [IUWP1_POL_WARR] end,
  [IUWP1_POL_TYPE] = case substring(@bitmap,13,1) & 16 when 16 then @c101 else [IUWP1_POL_TYPE] end,
  [IUWP1_RI_EVAL] = case substring(@bitmap,13,1) & 32 when 32 then @c102 else [IUWP1_RI_EVAL] end,
  [IUWP1_FAC_RQD] = case substring(@bitmap,13,1) & 64 when 64 then @c103 else [IUWP1_FAC_RQD] end,
  [IUWP1_EVAL_DT] = case substring(@bitmap,13,1) & 128 when 128 then @c104 else [IUWP1_EVAL_DT] end,
  [IUWP1_EVAL_BY] = case substring(@bitmap,14,1) & 1 when 1 then @c105 else [IUWP1_EVAL_BY] end,
  [IUWP1_LINK_FLD] = case substring(@bitmap,14,1) & 2 when 2 then @c106 else [IUWP1_LINK_FLD] end,
  [IUWP1_COV_NOTE_NO] = case substring(@bitmap,14,1) & 4 when 4 then @c107 else [IUWP1_COV_NOTE_NO] end,
  [IUWP1_COV_NOTE_DT] = case substring(@bitmap,14,1) & 8 when 8 then @c108 else [IUWP1_COV_NOTE_DT] end,
  [IUWP1_UWYR] = case substring(@bitmap,14,1) & 16 when 16 then @c109 else [IUWP1_UWYR] end,
  [IUWP1_INCR_SI] = case substring(@bitmap,14,1) & 32 when 32 then @c110 else [IUWP1_INCR_SI] end,
  [IUWP1_CES_X] = case substring(@bitmap,14,1) & 64 when 64 then @c111 else [IUWP1_CES_X] end,
  [IUWP1_RI_NM_CD] = case substring(@bitmap,14,1) & 128 when 128 then @c112 else [IUWP1_RI_NM_CD] end,
  [IUWP1_RI_TP] = case substring(@bitmap,15,1) & 1 when 1 then @c113 else [IUWP1_RI_TP] end,
  [IUWP1_ORG_SI_AMT] = case substring(@bitmap,15,1) & 2 when 2 then @c114 else [IUWP1_ORG_SI_AMT] end,
  [IUWP1_DR_TXT] = case substring(@bitmap,15,1) & 4 when 4 then @c115 else [IUWP1_DR_TXT] end,
  [IUWP1_DR_PR_NO] = case substring(@bitmap,15,1) & 8 when 8 then @c116 else [IUWP1_DR_PR_NO] end,
  [IUWP1_TRANS_ID] = case substring(@bitmap,15,1) & 16 when 16 then @c117 else [IUWP1_TRANS_ID] end,
  [IUWP1_LAST_COVG_SEQ] = case substring(@bitmap,15,1) & 32 when 32 then @c118 else [IUWP1_LAST_COVG_SEQ] end,
  [IUWP1_PRD_GP_CHG] = case substring(@bitmap,15,1) & 64 when 64 then @c119 else [IUWP1_PRD_GP_CHG] end,
  [IUWP1_BR_GP_CHG] = case substring(@bitmap,15,1) & 128 when 128 then @c120 else [IUWP1_BR_GP_CHG] end,
  [IUWP1_POL_ST] = case substring(@bitmap,16,1) & 1 when 1 then @c121 else [IUWP1_POL_ST] end,
  [IUWP1_COINS_PREM100X] = case substring(@bitmap,16,1) & 2 when 2 then @c122 else [IUWP1_COINS_PREM100X] end,
  [IUWP1_COINS_CLAIM100X] = case substring(@bitmap,16,1) & 4 when 4 then @c123 else [IUWP1_COINS_CLAIM100X] end,
  [IUWP1_COINS_FEEX] = case substring(@bitmap,16,1) & 8 when 8 then @c124 else [IUWP1_COINS_FEEX] end,
  [IUWP1_COINS_GN_IND] = case substring(@bitmap,16,1) & 16 when 16 then @c125 else [IUWP1_COINS_GN_IND] end,
  [IUWP1_COINS_CUR] = case substring(@bitmap,16,1) & 32 when 32 then @c126 else [IUWP1_COINS_CUR] end,
  [IUWP1_COINS_LEADER] = case substring(@bitmap,16,1) & 64 when 64 then @c127 else [IUWP1_COINS_LEADER] end,
  [IUWP1_COINS_LEADER_SHAREX] = case substring(@bitmap,16,1) & 128 when 128 then @c128 else [IUWP1_COINS_LEADER_SHAREX] end,
  [IUWP1_OLD_PRD_CD] = case substring(@bitmap,17,1) & 1 when 1 then @c129 else [IUWP1_OLD_PRD_CD] end,
  [IUWP1_OLD_BR_CD] = case substring(@bitmap,17,1) & 2 when 2 then @c130 else [IUWP1_OLD_BR_CD] end,
  [IUWP1_CAMP_CD] = case substring(@bitmap,17,1) & 4 when 4 then @c131 else [IUWP1_CAMP_CD] end,
  [IUWP1_POL_YR] = case substring(@bitmap,17,1) & 8 when 8 then @c132 else [IUWP1_POL_YR] end,
  [IUWP1_POL_LAST_ALT_NO] = case substring(@bitmap,17,1) & 16 when 16 then @c133 else [IUWP1_POL_LAST_ALT_NO] end,
  [IUWP1_CUM_ORG_SI_AMT] = case substring(@bitmap,17,1) & 32 when 32 then @c134 else [IUWP1_CUM_ORG_SI_AMT] end,
  [IUWP1_CUM_SI] = case substring(@bitmap,17,1) & 64 when 64 then @c135 else [IUWP1_CUM_SI] end,
  [IUWP1_PRODUCER_TYPE] = case substring(@bitmap,17,1) & 128 when 128 then @c136 else [IUWP1_PRODUCER_TYPE] end,
  [IUWP1_PRODUCER_CD] = case substring(@bitmap,18,1) & 1 when 1 then @c137 else [IUWP1_PRODUCER_CD] end,
  [IUWP1_UW_CD] = case substring(@bitmap,18,1) & 2 when 2 then @c138 else [IUWP1_UW_CD] end,
  [IUWP1_DR_PART] = case substring(@bitmap,18,1) & 4 when 4 then @c139 else [IUWP1_DR_PART] end,
  [IUWP1_METH_PAY] = case substring(@bitmap,18,1) & 8 when 8 then @c140 else [IUWP1_METH_PAY] end,
  [IUWP1_COLLECT_AGENT] = case substring(@bitmap,18,1) & 16 when 16 then @c141 else [IUWP1_COLLECT_AGENT] end,
  [IUWP1_INST_DT_ARRAY1] = case substring(@bitmap,18,1) & 32 when 32 then @c142 else [IUWP1_INST_DT_ARRAY1] end,
  [IUWP1_INST_DT_ARRAY2] = case substring(@bitmap,18,1) & 64 when 64 then @c143 else [IUWP1_INST_DT_ARRAY2] end,
  [IUWP1_INST_DT_ARRAY3] = case substring(@bitmap,18,1) & 128 when 128 then @c144 else [IUWP1_INST_DT_ARRAY3] end,
  [IUWP1_INST_DT_ARRAY4] = case substring(@bitmap,19,1) & 1 when 1 then @c145 else [IUWP1_INST_DT_ARRAY4] end,
  [IUWP1_INST_DT_ARRAY5] = case substring(@bitmap,19,1) & 2 when 2 then @c146 else [IUWP1_INST_DT_ARRAY5] end,
  [IUWP1_INST_DT_ARRAY6] = case substring(@bitmap,19,1) & 4 when 4 then @c147 else [IUWP1_INST_DT_ARRAY6] end,
  [IUWP1_INST_DT_ARRAY7] = case substring(@bitmap,19,1) & 8 when 8 then @c148 else [IUWP1_INST_DT_ARRAY7] end,
  [IUWP1_INST_DT_ARRAY8] = case substring(@bitmap,19,1) & 16 when 16 then @c149 else [IUWP1_INST_DT_ARRAY8] end,
  [IUWP1_INST_DT_ARRAY9] = case substring(@bitmap,19,1) & 32 when 32 then @c150 else [IUWP1_INST_DT_ARRAY9] end,
  [IUWP1_INST_DT_ARRAY10] = case substring(@bitmap,19,1) & 64 when 64 then @c151 else [IUWP1_INST_DT_ARRAY10] end,
  [IUWP1_INST_DT_ARRAY11] = case substring(@bitmap,19,1) & 128 when 128 then @c152 else [IUWP1_INST_DT_ARRAY11] end,
  [IUWP1_INST_DT_ARRAY12] = case substring(@bitmap,20,1) & 1 when 1 then @c153 else [IUWP1_INST_DT_ARRAY12] end,
  [IUWP1_INST_PER_ARRAY1] = case substring(@bitmap,20,1) & 2 when 2 then @c154 else [IUWP1_INST_PER_ARRAY1] end,
  [IUWP1_INST_PER_ARRAY2] = case substring(@bitmap,20,1) & 4 when 4 then @c155 else [IUWP1_INST_PER_ARRAY2] end,
  [IUWP1_INST_PER_ARRAY3] = case substring(@bitmap,20,1) & 8 when 8 then @c156 else [IUWP1_INST_PER_ARRAY3] end,
  [IUWP1_INST_PER_ARRAY4] = case substring(@bitmap,20,1) & 16 when 16 then @c157 else [IUWP1_INST_PER_ARRAY4] end,
  [IUWP1_INST_PER_ARRAY5] = case substring(@bitmap,20,1) & 32 when 32 then @c158 else [IUWP1_INST_PER_ARRAY5] end,
  [IUWP1_INST_PER_ARRAY6] = case substring(@bitmap,20,1) & 64 when 64 then @c159 else [IUWP1_INST_PER_ARRAY6] end,
  [IUWP1_INST_PER_ARRAY7] = case substring(@bitmap,20,1) & 128 when 128 then @c160 else [IUWP1_INST_PER_ARRAY7] end,
  [IUWP1_INST_PER_ARRAY8] = case substring(@bitmap,21,1) & 1 when 1 then @c161 else [IUWP1_INST_PER_ARRAY8] end,
  [IUWP1_INST_PER_ARRAY9] = case substring(@bitmap,21,1) & 2 when 2 then @c162 else [IUWP1_INST_PER_ARRAY9] end,
  [IUWP1_INST_PER_ARRAY10] = case substring(@bitmap,21,1) & 4 when 4 then @c163 else [IUWP1_INST_PER_ARRAY10] end,
  [IUWP1_INST_PER_ARRAY11] = case substring(@bitmap,21,1) & 8 when 8 then @c164 else [IUWP1_INST_PER_ARRAY11] end,
  [IUWP1_INST_PER_ARRAY12] = case substring(@bitmap,21,1) & 16 when 16 then @c165 else [IUWP1_INST_PER_ARRAY12] end,
  [IUWP1_REASON_CD] = case substring(@bitmap,21,1) & 32 when 32 then @c166 else [IUWP1_REASON_CD] end,
  [IUWP1_PLAN_NO] = case substring(@bitmap,21,1) & 64 when 64 then @c167 else [IUWP1_PLAN_NO] end,
  [IUWP1_DECLN_NO] = case substring(@bitmap,21,1) & 128 when 128 then @c168 else [IUWP1_DECLN_NO] end,
  [IUWP1_COMBINE_DEBIT_FLG] = case substring(@bitmap,22,1) & 1 when 1 then @c169 else [IUWP1_COMBINE_DEBIT_FLG] end,
  [IUWP1_COMBINE_DEBIT_NO] = case substring(@bitmap,22,1) & 2 when 2 then @c170 else [IUWP1_COMBINE_DEBIT_NO] end,
  [IUWP1_NO_CLM] = case substring(@bitmap,22,1) & 4 when 4 then @c171 else [IUWP1_NO_CLM] end,
  [IUWP1_CLM_INCURRED] = case substring(@bitmap,22,1) & 8 when 8 then @c172 else [IUWP1_CLM_INCURRED] end,
  [IUWP1_CLM_OS] = case substring(@bitmap,22,1) & 16 when 16 then @c173 else [IUWP1_CLM_OS] end,
  [IUWP1_CLM_PAID] = case substring(@bitmap,22,1) & 32 when 32 then @c174 else [IUWP1_CLM_PAID] end,
  [IUWP1_OWN_CLM_INCURRED] = case substring(@bitmap,22,1) & 64 when 64 then @c175 else [IUWP1_OWN_CLM_INCURRED] end,
  [IUWP1_OWN_CLM_OS] = case substring(@bitmap,22,1) & 128 when 128 then @c176 else [IUWP1_OWN_CLM_OS] end,
  [IUWP1_OWN_CLM_PAID] = case substring(@bitmap,23,1) & 1 when 1 then @c177 else [IUWP1_OWN_CLM_PAID] end,
  [ZS_TDAV1] = case substring(@bitmap,23,1) & 2 when 2 then @c178 else [ZS_TDAV1] end,
  [ZS_TDAV2] = case substring(@bitmap,23,1) & 4 when 4 then @c179 else [ZS_TDAV2] end,
  [IUWP1_GP_TP] = case substring(@bitmap,23,1) & 8 when 8 then @c180 else [IUWP1_GP_TP] end,
  [IUWP1_SERV_ID] = case substring(@bitmap,23,1) & 16 when 16 then @c181 else [IUWP1_SERV_ID] end,
  [IUWP1_SYN_KEY] = case substring(@bitmap,23,1) & 32 when 32 then @c182 else [IUWP1_SYN_KEY] end,
  [IUWP1_COBROKER] = case substring(@bitmap,23,1) & 64 when 64 then @c183 else [IUWP1_COBROKER] end,
  [IUWP1_PROPOSAL_DT] = case substring(@bitmap,23,1) & 128 when 128 then @c184 else [IUWP1_PROPOSAL_DT] end,
  [IUWP1_PROPOSAL_TM] = case substring(@bitmap,24,1) & 1 when 1 then @c185 else [IUWP1_PROPOSAL_TM] end,
  [IUWP1_ICP_TM] = case substring(@bitmap,24,1) & 2 when 2 then @c186 else [IUWP1_ICP_TM] end,
  [IUWP1_EXP_TM] = case substring(@bitmap,24,1) & 4 when 4 then @c187 else [IUWP1_EXP_TM] end,
  [IUWP1_BILL_FLG] = case substring(@bitmap,24,1) & 8 when 8 then @c188 else [IUWP1_BILL_FLG] end,
  [IUWP1_NO_COPIES] = case substring(@bitmap,24,1) & 16 when 16 then @c189 else [IUWP1_NO_COPIES] end,
  [IUWP1_ENTRY_OPR] = case substring(@bitmap,24,1) & 32 when 32 then @c190 else [IUWP1_ENTRY_OPR] end,
  [IUWP1_ENTRY_DT] = case substring(@bitmap,24,1) & 64 when 64 then @c191 else [IUWP1_ENTRY_DT] end,
  [IUWP1_ENTRY_TM] = case substring(@bitmap,24,1) & 128 when 128 then @c192 else [IUWP1_ENTRY_TM] end,
  [IUWP1_ENTRY_SERV] = case substring(@bitmap,25,1) & 1 when 1 then @c193 else [IUWP1_ENTRY_SERV] end,
  [IUWP1_POST_TM] = case substring(@bitmap,25,1) & 2 when 2 then @c194 else [IUWP1_POST_TM] end,
  [IUWP1_POST_SERV] = case substring(@bitmap,25,1) & 4 when 4 then @c195 else [IUWP1_POST_SERV] end,
  [IUWP1_COLLECT_AGT_REF] = case substring(@bitmap,25,1) & 8 when 8 then @c196 else [IUWP1_COLLECT_AGT_REF] end,
  [IUWP1_MANDT_SERV] = case substring(@bitmap,25,1) & 16 when 16 then @c197 else [IUWP1_MANDT_SERV] end,
  [IUWP1_MANDT_SYN] = case substring(@bitmap,25,1) & 32 when 32 then @c198 else [IUWP1_MANDT_SYN] end,
  [IUWP1_1ST_PAY_MTH] = case substring(@bitmap,25,1) & 64 when 64 then @c199 else [IUWP1_1ST_PAY_MTH] end,
  [IUWP1_2ND_PAY_MTH] = case substring(@bitmap,25,1) & 128 when 128 then @c200 else [IUWP1_2ND_PAY_MTH] end,
  [IUWP1_1ST_DUE_DT] = case substring(@bitmap,26,1) & 1 when 1 then @c201 else [IUWP1_1ST_DUE_DT] end,
  [IUWP1_2ND_DUE_DT] = case substring(@bitmap,26,1) & 2 when 2 then @c202 else [IUWP1_2ND_DUE_DT] end,
  [IUWP1_DR_COUNT] = case substring(@bitmap,26,1) & 4 when 4 then @c203 else [IUWP1_DR_COUNT] end,
  [IUWP1_ENDT_REAS] = case substring(@bitmap,26,1) & 8 when 8 then @c204 else [IUWP1_ENDT_REAS] end,
  [IUWP1_AGT_MVMT_NO] = case substring(@bitmap,26,1) & 16 when 16 then @c205 else [IUWP1_AGT_MVMT_NO] end,
  [IUWP1_CLI_MVMT_NO] = case substring(@bitmap,26,1) & 32 when 32 then @c206 else [IUWP1_CLI_MVMT_NO] end,
  [IUWP1_COLL_STOP] = case substring(@bitmap,26,1) & 64 when 64 then @c207 else [IUWP1_COLL_STOP] end,
  [IUWP1_DELIVERY_MODE] = case substring(@bitmap,26,1) & 128 when 128 then @c208 else [IUWP1_DELIVERY_MODE] end,
  [IUWP1_SURNAME_FR] = case substring(@bitmap,27,1) & 1 when 1 then @c209 else [IUWP1_SURNAME_FR] end,
  [IUWP1_ONLINE_RI] = case substring(@bitmap,27,1) & 2 when 2 then @c210 else [IUWP1_ONLINE_RI] end,
  [IUWP1_ROLLOVER] = case substring(@bitmap,27,1) & 4 when 4 then @c211 else [IUWP1_ROLLOVER] end,
  [IUWP1_DECL_DOC_STATUS] = case substring(@bitmap,27,1) & 8 when 8 then @c212 else [IUWP1_DECL_DOC_STATUS] end,
  [IUWP1_IDV_FLG] = case substring(@bitmap,27,1) & 16 when 16 then @c213 else [IUWP1_IDV_FLG] end,
  [IUWP1_CUM_ORG_SI_AMT_BASE] = case substring(@bitmap,27,1) & 32 when 32 then @c214 else [IUWP1_CUM_ORG_SI_AMT_BASE] end,
  [IUWP1_CUM_SI_BASE] = case substring(@bitmap,27,1) & 64 when 64 then @c215 else [IUWP1_CUM_SI_BASE] end,
  [IUWP1_CLM_INCURRED_BASE] = case substring(@bitmap,27,1) & 128 when 128 then @c216 else [IUWP1_CLM_INCURRED_BASE] end,
  [IUWP1_CLM_OS_BASE] = case substring(@bitmap,28,1) & 1 when 1 then @c217 else [IUWP1_CLM_OS_BASE] end,
  [IUWP1_CLM_PAID_BASE] = case substring(@bitmap,28,1) & 2 when 2 then @c218 else [IUWP1_CLM_PAID_BASE] end,
  [IUWP1_OWN_CLM_INCURRED_BASE] = case substring(@bitmap,28,1) & 4 when 4 then @c219 else [IUWP1_OWN_CLM_INCURRED_BASE] end,
  [IUWP1_OWN_CLM_OS_BASE] = case substring(@bitmap,28,1) & 8 when 8 then @c220 else [IUWP1_OWN_CLM_OS_BASE] end,
  [IUWP1_OWN_CLM_PAID_BASE] = case substring(@bitmap,28,1) & 16 when 16 then @c221 else [IUWP1_OWN_CLM_PAID_BASE] end,
  [IUWP1_RI_RETN_BASE] = case substring(@bitmap,28,1) & 32 when 32 then @c222 else [IUWP1_RI_RETN_BASE] end,
  [IUWP1_INCR_SI_BASE] = case substring(@bitmap,28,1) & 64 when 64 then @c223 else [IUWP1_INCR_SI_BASE] end,
  [IUWP1_ORG_SI_AMT_BASE] = case substring(@bitmap,28,1) & 128 when 128 then @c224 else [IUWP1_ORG_SI_AMT_BASE] end,
  [IUWP1_QUOT_NO] = case substring(@bitmap,29,1) & 1 when 1 then @c225 else [IUWP1_QUOT_NO] end,
  [IUWP1_QUOT_ENDT_NO] = case substring(@bitmap,29,1) & 2 when 2 then @c226 else [IUWP1_QUOT_ENDT_NO] end,
  [IUWP1_QUOT_OPT_NO] = case substring(@bitmap,29,1) & 4 when 4 then @c227 else [IUWP1_QUOT_OPT_NO] end,
  [IUWP1_ITEM_SECT_DEF_FLAG] = case substring(@bitmap,29,1) & 8 when 8 then @c228 else [IUWP1_ITEM_SECT_DEF_FLAG] end,
  [IUWP1_MTN_FLG] = case substring(@bitmap,29,1) & 16 when 16 then @c229 else [IUWP1_MTN_FLG] end,
  [IUWP1_MTN_DAYS] = case substring(@bitmap,29,1) & 32 when 32 then @c230 else [IUWP1_MTN_DAYS] end,
  [GROUP_TYPE] = case substring(@bitmap,29,1) & 64 when 64 then @c231 else [GROUP_TYPE] end,
  [IUWP1_ACTIVE_ITEMS] = case substring(@bitmap,29,1) & 128 when 128 then @c232 else [IUWP1_ACTIVE_ITEMS] end,
  [IUWP1_STL_TYPE] = case substring(@bitmap,30,1) & 1 when 1 then @c233 else [IUWP1_STL_TYPE] end,
  [IUWP1_SB_OPT] = case substring(@bitmap,30,1) & 2 when 2 then @c234 else [IUWP1_SB_OPT] end,
  [IUWP1_PREM_BOOKING_ON] = case substring(@bitmap,30,1) & 4 when 4 then @c235 else [IUWP1_PREM_BOOKING_ON] end,
  [IUWP1_DED_TXT1] = case substring(@bitmap,30,1) & 8 when 8 then @c236 else [IUWP1_DED_TXT1] end,
  [IUWP1_DED_TXT2] = case substring(@bitmap,30,1) & 16 when 16 then @c237 else [IUWP1_DED_TXT2] end,
  [IUWP1_DED_TXT3] = case substring(@bitmap,30,1) & 32 when 32 then @c238 else [IUWP1_DED_TXT3] end,
  [IUWP1_DED_TXT4] = case substring(@bitmap,30,1) & 64 when 64 then @c239 else [IUWP1_DED_TXT4] end,
  [IUWP1_DED_TXT5] = case substring(@bitmap,30,1) & 128 when 128 then @c240 else [IUWP1_DED_TXT5] end,
  [IUWP1_PRTY_EXIST] = case substring(@bitmap,31,1) & 1 when 1 then @c241 else [IUWP1_PRTY_EXIST] end,
  [IUWP1_CREATE_PRTY] = case substring(@bitmap,31,1) & 2 when 2 then @c242 else [IUWP1_CREATE_PRTY] end,
  [IUWP1_CP_MLADR_IM] = case substring(@bitmap,31,1) & 4 when 4 then @c243 else [IUWP1_CP_MLADR_IM] end,
  [IUWFGH_TOTAL_INS_MEMB] = case substring(@bitmap,31,1) & 8 when 8 then @c244 else [IUWFGH_TOTAL_INS_MEMB] end,
  [IUWP1_TRAVEL_FLAG] = case substring(@bitmap,31,1) & 16 when 16 then @c245 else [IUWP1_TRAVEL_FLAG] end,
  [IUWP1_MTN_FRM_DT] = case substring(@bitmap,31,1) & 32 when 32 then @c246 else [IUWP1_MTN_FRM_DT] end,
  [IUWP1_MTN_TO_DT] = case substring(@bitmap,31,1) & 64 when 64 then @c247 else [IUWP1_MTN_TO_DT] end,
  [IUWP1_SUB_PRD_CD] = case substring(@bitmap,31,1) & 128 when 128 then @c248 else [IUWP1_SUB_PRD_CD] end   where [IUWP1_POL_NO] = @pkc1
  and [IUWP1_POL_ENDT_NO] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP1_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP1_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL1A]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMPL1A] set
  [IUWP1_CAT_CD] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP1_CAT_CD] end,
  [IUWP1_BR_CD] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP1_BR_CD] end,
  [IUWP1_PRD_CD] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP1_PRD_CD] end,
  [IUWP1_ACC_CD] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP1_ACC_CD] end,
  [IUWP1_CLI_CD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP1_CLI_CD] end,
  [IUWP1_NM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP1_NM] end,
  [IUWP1_TTL] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP1_TTL] end,
  [IUWP1_CLI_ADDR_1] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP1_CLI_ADDR_1] end,
  [IUWP1_CLI_ADDR_2] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP1_CLI_ADDR_2] end,
  [IUWP1_CLI_ADDR_3] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP1_CLI_ADDR_3] end,
  [IUWP1_NEW_RN_IND] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP1_NEW_RN_IND] end,
  [IUWP1_RN_CD] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP1_RN_CD] end,
  [IUWP1_OLD_POL_NO] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP1_OLD_POL_NO] end,
  [IUWP1_TERM] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP1_TERM] end,
  [IUWP1_ST_TAB_CD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWP1_ST_TAB_CD] end,
  [IUWP1_ICP_DT] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWP1_ICP_DT] end,
  [IUWP1_EXP_DT] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP1_EXP_DT] end,
  [IUWP1_ISS_DT] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP1_ISS_DT] end,
  [IUWP1_ACC_DT] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP1_ACC_DT] end,
  [IUWP1_SI_CUR] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP1_SI_CUR] end,
  [IUWP1_SI_CUR_RT_HM] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IUWP1_SI_CUR_RT_HM] end,
  [IUWP1_SI_CUR_RT_ALT] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWP1_SI_CUR_RT_ALT] end,
  [IUWP1_SI_FAC_HM] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWP1_SI_FAC_HM] end,
  [IUWP1_SI_FAC_ALT] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWP1_SI_FAC_ALT] end,
  [IUWP1_PRM_CUR] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWP1_PRM_CUR] end,
  [IUWP1_PRM_CUR_RT_HM] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWP1_PRM_CUR_RT_HM] end,
  [IUWP1_PRM_CUR_RT_ALT] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWP1_PRM_CUR_RT_ALT] end,
  [IUWP1_PRM_FAC_HM] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWP1_PRM_FAC_HM] end,
  [IUWP1_PRM_FAC_ALT] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWP1_PRM_FAC_ALT] end,
  [IUWP1_ENDT_CD] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWP1_ENDT_CD] end,
  [IUWP1_POL_NO_GEN_ID] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWP1_POL_NO_GEN_ID] end,
  [IUWP1_POL_SER] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWP1_POL_SER] end,
  [IUWP1_RSK_CAT] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IUWP1_RSK_CAT] end,
  [IUWP1_ENQ_KEY_1] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IUWP1_ENQ_KEY_1] end,
  [IUWP1_ENQ_KEY_2] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWP1_ENQ_KEY_2] end,
  [IUWP1_COINS_TP] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWP1_COINS_TP] end,
  [IUWP1_COINS_DET] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IUWP1_COINS_DET] end,
  [IUWP1_COINS_SHARE] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IUWP1_COINS_SHARE] end,
  [IUWP1_DR_NOTE_ISS] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IUWP1_DR_NOTE_ISS] end,
  [IUWP1_DR_NOTE_BAS] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IUWP1_DR_NOTE_BAS] end,
  [IUWP1_NO_INST] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IUWP1_NO_INST] end,
  [IUWP1_INST_OPT] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IUWP1_INST_OPT] end,
  [IUWP1_ENDT_EX_FOLLOW] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IUWP1_ENDT_EX_FOLLOW] end,
  [IUWP1_ENDT_IN_FOLLOW] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IUWP1_ENDT_IN_FOLLOW] end,
  [IUWP1_PRT_OPT] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IUWP1_PRT_OPT] end,
  [IUWP1_RI_IND] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IUWP1_RI_IND] end,
  [IUWP1_DT_OVR] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IUWP1_DT_OVR] end,
  [IUWP1_PRD_CL_GP] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IUWP1_PRD_CL_GP] end,
  [IUWP1_EFF_DT] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IUWP1_EFF_DT] end,
  [IUWP1_FILLER_1] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IUWP1_FILLER_1] end,
  [IUWP1_FILLER_2] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IUWP1_FILLER_2] end,
  [IUWP1_FILLER_3] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IUWP1_FILLER_3] end,
  [IUWP1_FILLER_4] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IUWP1_FILLER_4] end,
  [IUWP1_FILLER_5] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IUWP1_FILLER_5] end,
  [IUWP1_FILLER_6] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IUWP1_FILLER_6] end,
  [IUWP1_FILLER_7] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IUWP1_FILLER_7] end,
  [IUWP1_FILLER_8] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IUWP1_FILLER_8] end,
  [IUWP1_FILLER_9] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [IUWP1_FILLER_9] end,
  [IUWP1_FILLER_10] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [IUWP1_FILLER_10] end,
  [IUWP1_FILLER_11] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [IUWP1_FILLER_11] end,
  [IUWP1_ADDL_CLI_NM_1] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [IUWP1_ADDL_CLI_NM_1] end,
  [IUWP1_ADDL_CLI_NM_2] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IUWP1_ADDL_CLI_NM_2] end,
  [IUWP1_CLI_ADDR_4] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [IUWP1_CLI_ADDR_4] end,
  [IUWP1_CLI_ADDR_5] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [IUWP1_CLI_ADDR_5] end,
  [IUWP1_CLI_ADDR_6] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [IUWP1_CLI_ADDR_6] end,
  [IUWP1_TERR] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [IUWP1_TERR] end,
  [IUWP1_DOM] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IUWP1_DOM] end,
  [IUWP1_BUS_TP] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [IUWP1_BUS_TP] end,
  [IUWP1_OTH_INT_PTY_1] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [IUWP1_OTH_INT_PTY_1] end,
  [IUWP1_OTH_INT_PTY_2] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [IUWP1_OTH_INT_PTY_2] end,
  [IUWP1_OTH_INT_PTY_3] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [IUWP1_OTH_INT_PTY_3] end,
  [IUWP1_OTH_INT_PTY_4] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [IUWP1_OTH_INT_PTY_4] end,
  [IUWP1_OTH_INT_PTY_5] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [IUWP1_OTH_INT_PTY_5] end,
  [IUWP1_OTH_INT_PTY_CD1] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [IUWP1_OTH_INT_PTY_CD1] end,
  [IUWP1_OTH_INT_PTY_CD2] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [IUWP1_OTH_INT_PTY_CD2] end,
  [IUWP1_OTH_INT_PTY_CD3] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [IUWP1_OTH_INT_PTY_CD3] end,
  [IUWP1_OTH_INT_PTY_CD4] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [IUWP1_OTH_INT_PTY_CD4] end,
  [IUWP1_OTH_INT_PTY_CD5] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [IUWP1_OTH_INT_PTY_CD5] end,
  [IUWP1_EXTN_IND] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [IUWP1_EXTN_IND] end,
  [IUWP1_WK_TRM_ID] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [IUWP1_WK_TRM_ID] end,
  [IUWP1_ENT_ID] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [IUWP1_ENT_ID] end,
  [IUWP1_ENT_TRM_ID] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [IUWP1_ENT_TRM_ID] end,
  [IUWP1_ENT_FNC_ID] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [IUWP1_ENT_FNC_ID] end,
  [IUWP1_ENT_DT] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [IUWP1_ENT_DT] end,
  [IUWP1_ENT_TM] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [IUWP1_ENT_TM] end,
  [IUWP1_ENT_MOD] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [IUWP1_ENT_MOD] end,
  [IUWP1_ORACC_CD] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [IUWP1_ORACC_CD] end,
  [IUWP1_ACC_REF_NO] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [IUWP1_ACC_REF_NO] end,
  [IUWP1_CLI_REF_NO] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [IUWP1_CLI_REF_NO] end,
  [IUWP1_INSTL_MODE] = case substring(@bitmap,12,1) & 8 when 8 then @c92 else [IUWP1_INSTL_MODE] end,
  [IUWP1_POL_ENDT_TXT] = case substring(@bitmap,12,1) & 16 when 16 then @c93 else [IUWP1_POL_ENDT_TXT] end,
  [IUWP1_RI_MTHD] = case substring(@bitmap,12,1) & 32 when 32 then @c94 else [IUWP1_RI_MTHD] end,
  [IUWP1_RI_LVL] = case substring(@bitmap,12,1) & 64 when 64 then @c95 else [IUWP1_RI_LVL] end,
  [IUWP1_RI_RETN] = case substring(@bitmap,12,1) & 128 when 128 then @c96 else [IUWP1_RI_RETN] end,
  [IUWP1_RI_RETN_PER] = case substring(@bitmap,13,1) & 1 when 1 then @c97 else [IUWP1_RI_RETN_PER] end,
  [IUWP1_POL_CREF_TYPE] = case substring(@bitmap,13,1) & 2 when 2 then @c98 else [IUWP1_POL_CREF_TYPE] end,
  [IUWP1_POL_CREF_NO] = case substring(@bitmap,13,1) & 4 when 4 then @c99 else [IUWP1_POL_CREF_NO] end,
  [IUWP1_POL_WARR] = case substring(@bitmap,13,1) & 8 when 8 then @c100 else [IUWP1_POL_WARR] end,
  [IUWP1_POL_TYPE] = case substring(@bitmap,13,1) & 16 when 16 then @c101 else [IUWP1_POL_TYPE] end,
  [IUWP1_RI_EVAL] = case substring(@bitmap,13,1) & 32 when 32 then @c102 else [IUWP1_RI_EVAL] end,
  [IUWP1_FAC_RQD] = case substring(@bitmap,13,1) & 64 when 64 then @c103 else [IUWP1_FAC_RQD] end,
  [IUWP1_EVAL_DT] = case substring(@bitmap,13,1) & 128 when 128 then @c104 else [IUWP1_EVAL_DT] end,
  [IUWP1_EVAL_BY] = case substring(@bitmap,14,1) & 1 when 1 then @c105 else [IUWP1_EVAL_BY] end,
  [IUWP1_LINK_FLD] = case substring(@bitmap,14,1) & 2 when 2 then @c106 else [IUWP1_LINK_FLD] end,
  [IUWP1_COV_NOTE_NO] = case substring(@bitmap,14,1) & 4 when 4 then @c107 else [IUWP1_COV_NOTE_NO] end,
  [IUWP1_COV_NOTE_DT] = case substring(@bitmap,14,1) & 8 when 8 then @c108 else [IUWP1_COV_NOTE_DT] end,
  [IUWP1_UWYR] = case substring(@bitmap,14,1) & 16 when 16 then @c109 else [IUWP1_UWYR] end,
  [IUWP1_INCR_SI] = case substring(@bitmap,14,1) & 32 when 32 then @c110 else [IUWP1_INCR_SI] end,
  [IUWP1_CES_X] = case substring(@bitmap,14,1) & 64 when 64 then @c111 else [IUWP1_CES_X] end,
  [IUWP1_RI_NM_CD] = case substring(@bitmap,14,1) & 128 when 128 then @c112 else [IUWP1_RI_NM_CD] end,
  [IUWP1_RI_TP] = case substring(@bitmap,15,1) & 1 when 1 then @c113 else [IUWP1_RI_TP] end,
  [IUWP1_ORG_SI_AMT] = case substring(@bitmap,15,1) & 2 when 2 then @c114 else [IUWP1_ORG_SI_AMT] end,
  [IUWP1_DR_TXT] = case substring(@bitmap,15,1) & 4 when 4 then @c115 else [IUWP1_DR_TXT] end,
  [IUWP1_DR_PR_NO] = case substring(@bitmap,15,1) & 8 when 8 then @c116 else [IUWP1_DR_PR_NO] end,
  [IUWP1_TRANS_ID] = case substring(@bitmap,15,1) & 16 when 16 then @c117 else [IUWP1_TRANS_ID] end,
  [IUWP1_LAST_COVG_SEQ] = case substring(@bitmap,15,1) & 32 when 32 then @c118 else [IUWP1_LAST_COVG_SEQ] end,
  [IUWP1_PRD_GP_CHG] = case substring(@bitmap,15,1) & 64 when 64 then @c119 else [IUWP1_PRD_GP_CHG] end,
  [IUWP1_BR_GP_CHG] = case substring(@bitmap,15,1) & 128 when 128 then @c120 else [IUWP1_BR_GP_CHG] end,
  [IUWP1_POL_ST] = case substring(@bitmap,16,1) & 1 when 1 then @c121 else [IUWP1_POL_ST] end,
  [IUWP1_COINS_PREM100X] = case substring(@bitmap,16,1) & 2 when 2 then @c122 else [IUWP1_COINS_PREM100X] end,
  [IUWP1_COINS_CLAIM100X] = case substring(@bitmap,16,1) & 4 when 4 then @c123 else [IUWP1_COINS_CLAIM100X] end,
  [IUWP1_COINS_FEEX] = case substring(@bitmap,16,1) & 8 when 8 then @c124 else [IUWP1_COINS_FEEX] end,
  [IUWP1_COINS_GN_IND] = case substring(@bitmap,16,1) & 16 when 16 then @c125 else [IUWP1_COINS_GN_IND] end,
  [IUWP1_COINS_CUR] = case substring(@bitmap,16,1) & 32 when 32 then @c126 else [IUWP1_COINS_CUR] end,
  [IUWP1_COINS_LEADER] = case substring(@bitmap,16,1) & 64 when 64 then @c127 else [IUWP1_COINS_LEADER] end,
  [IUWP1_COINS_LEADER_SHAREX] = case substring(@bitmap,16,1) & 128 when 128 then @c128 else [IUWP1_COINS_LEADER_SHAREX] end,
  [IUWP1_OLD_PRD_CD] = case substring(@bitmap,17,1) & 1 when 1 then @c129 else [IUWP1_OLD_PRD_CD] end,
  [IUWP1_OLD_BR_CD] = case substring(@bitmap,17,1) & 2 when 2 then @c130 else [IUWP1_OLD_BR_CD] end,
  [IUWP1_CAMP_CD] = case substring(@bitmap,17,1) & 4 when 4 then @c131 else [IUWP1_CAMP_CD] end,
  [IUWP1_POL_YR] = case substring(@bitmap,17,1) & 8 when 8 then @c132 else [IUWP1_POL_YR] end,
  [IUWP1_POL_LAST_ALT_NO] = case substring(@bitmap,17,1) & 16 when 16 then @c133 else [IUWP1_POL_LAST_ALT_NO] end,
  [IUWP1_CUM_ORG_SI_AMT] = case substring(@bitmap,17,1) & 32 when 32 then @c134 else [IUWP1_CUM_ORG_SI_AMT] end,
  [IUWP1_CUM_SI] = case substring(@bitmap,17,1) & 64 when 64 then @c135 else [IUWP1_CUM_SI] end,
  [IUWP1_PRODUCER_TYPE] = case substring(@bitmap,17,1) & 128 when 128 then @c136 else [IUWP1_PRODUCER_TYPE] end,
  [IUWP1_PRODUCER_CD] = case substring(@bitmap,18,1) & 1 when 1 then @c137 else [IUWP1_PRODUCER_CD] end,
  [IUWP1_UW_CD] = case substring(@bitmap,18,1) & 2 when 2 then @c138 else [IUWP1_UW_CD] end,
  [IUWP1_DR_PART] = case substring(@bitmap,18,1) & 4 when 4 then @c139 else [IUWP1_DR_PART] end,
  [IUWP1_METH_PAY] = case substring(@bitmap,18,1) & 8 when 8 then @c140 else [IUWP1_METH_PAY] end,
  [IUWP1_COLLECT_AGENT] = case substring(@bitmap,18,1) & 16 when 16 then @c141 else [IUWP1_COLLECT_AGENT] end,
  [IUWP1_INST_DT_ARRAY1] = case substring(@bitmap,18,1) & 32 when 32 then @c142 else [IUWP1_INST_DT_ARRAY1] end,
  [IUWP1_INST_DT_ARRAY2] = case substring(@bitmap,18,1) & 64 when 64 then @c143 else [IUWP1_INST_DT_ARRAY2] end,
  [IUWP1_INST_DT_ARRAY3] = case substring(@bitmap,18,1) & 128 when 128 then @c144 else [IUWP1_INST_DT_ARRAY3] end,
  [IUWP1_INST_DT_ARRAY4] = case substring(@bitmap,19,1) & 1 when 1 then @c145 else [IUWP1_INST_DT_ARRAY4] end,
  [IUWP1_INST_DT_ARRAY5] = case substring(@bitmap,19,1) & 2 when 2 then @c146 else [IUWP1_INST_DT_ARRAY5] end,
  [IUWP1_INST_DT_ARRAY6] = case substring(@bitmap,19,1) & 4 when 4 then @c147 else [IUWP1_INST_DT_ARRAY6] end,
  [IUWP1_INST_DT_ARRAY7] = case substring(@bitmap,19,1) & 8 when 8 then @c148 else [IUWP1_INST_DT_ARRAY7] end,
  [IUWP1_INST_DT_ARRAY8] = case substring(@bitmap,19,1) & 16 when 16 then @c149 else [IUWP1_INST_DT_ARRAY8] end,
  [IUWP1_INST_DT_ARRAY9] = case substring(@bitmap,19,1) & 32 when 32 then @c150 else [IUWP1_INST_DT_ARRAY9] end,
  [IUWP1_INST_DT_ARRAY10] = case substring(@bitmap,19,1) & 64 when 64 then @c151 else [IUWP1_INST_DT_ARRAY10] end,
  [IUWP1_INST_DT_ARRAY11] = case substring(@bitmap,19,1) & 128 when 128 then @c152 else [IUWP1_INST_DT_ARRAY11] end,
  [IUWP1_INST_DT_ARRAY12] = case substring(@bitmap,20,1) & 1 when 1 then @c153 else [IUWP1_INST_DT_ARRAY12] end,
  [IUWP1_INST_PER_ARRAY1] = case substring(@bitmap,20,1) & 2 when 2 then @c154 else [IUWP1_INST_PER_ARRAY1] end,
  [IUWP1_INST_PER_ARRAY2] = case substring(@bitmap,20,1) & 4 when 4 then @c155 else [IUWP1_INST_PER_ARRAY2] end,
  [IUWP1_INST_PER_ARRAY3] = case substring(@bitmap,20,1) & 8 when 8 then @c156 else [IUWP1_INST_PER_ARRAY3] end,
  [IUWP1_INST_PER_ARRAY4] = case substring(@bitmap,20,1) & 16 when 16 then @c157 else [IUWP1_INST_PER_ARRAY4] end,
  [IUWP1_INST_PER_ARRAY5] = case substring(@bitmap,20,1) & 32 when 32 then @c158 else [IUWP1_INST_PER_ARRAY5] end,
  [IUWP1_INST_PER_ARRAY6] = case substring(@bitmap,20,1) & 64 when 64 then @c159 else [IUWP1_INST_PER_ARRAY6] end,
  [IUWP1_INST_PER_ARRAY7] = case substring(@bitmap,20,1) & 128 when 128 then @c160 else [IUWP1_INST_PER_ARRAY7] end,
  [IUWP1_INST_PER_ARRAY8] = case substring(@bitmap,21,1) & 1 when 1 then @c161 else [IUWP1_INST_PER_ARRAY8] end,
  [IUWP1_INST_PER_ARRAY9] = case substring(@bitmap,21,1) & 2 when 2 then @c162 else [IUWP1_INST_PER_ARRAY9] end,
  [IUWP1_INST_PER_ARRAY10] = case substring(@bitmap,21,1) & 4 when 4 then @c163 else [IUWP1_INST_PER_ARRAY10] end,
  [IUWP1_INST_PER_ARRAY11] = case substring(@bitmap,21,1) & 8 when 8 then @c164 else [IUWP1_INST_PER_ARRAY11] end,
  [IUWP1_INST_PER_ARRAY12] = case substring(@bitmap,21,1) & 16 when 16 then @c165 else [IUWP1_INST_PER_ARRAY12] end,
  [IUWP1_REASON_CD] = case substring(@bitmap,21,1) & 32 when 32 then @c166 else [IUWP1_REASON_CD] end,
  [IUWP1_PLAN_NO] = case substring(@bitmap,21,1) & 64 when 64 then @c167 else [IUWP1_PLAN_NO] end,
  [IUWP1_DECLN_NO] = case substring(@bitmap,21,1) & 128 when 128 then @c168 else [IUWP1_DECLN_NO] end,
  [IUWP1_COMBINE_DEBIT_FLG] = case substring(@bitmap,22,1) & 1 when 1 then @c169 else [IUWP1_COMBINE_DEBIT_FLG] end,
  [IUWP1_COMBINE_DEBIT_NO] = case substring(@bitmap,22,1) & 2 when 2 then @c170 else [IUWP1_COMBINE_DEBIT_NO] end,
  [IUWP1_NO_CLM] = case substring(@bitmap,22,1) & 4 when 4 then @c171 else [IUWP1_NO_CLM] end,
  [IUWP1_CLM_INCURRED] = case substring(@bitmap,22,1) & 8 when 8 then @c172 else [IUWP1_CLM_INCURRED] end,
  [IUWP1_CLM_OS] = case substring(@bitmap,22,1) & 16 when 16 then @c173 else [IUWP1_CLM_OS] end,
  [IUWP1_CLM_PAID] = case substring(@bitmap,22,1) & 32 when 32 then @c174 else [IUWP1_CLM_PAID] end,
  [IUWP1_OWN_CLM_INCURRED] = case substring(@bitmap,22,1) & 64 when 64 then @c175 else [IUWP1_OWN_CLM_INCURRED] end,
  [IUWP1_OWN_CLM_OS] = case substring(@bitmap,22,1) & 128 when 128 then @c176 else [IUWP1_OWN_CLM_OS] end,
  [IUWP1_OWN_CLM_PAID] = case substring(@bitmap,23,1) & 1 when 1 then @c177 else [IUWP1_OWN_CLM_PAID] end,
  [ZS_TDAV1] = case substring(@bitmap,23,1) & 2 when 2 then @c178 else [ZS_TDAV1] end,
  [ZS_TDAV2] = case substring(@bitmap,23,1) & 4 when 4 then @c179 else [ZS_TDAV2] end,
  [IUWP1_GP_TP] = case substring(@bitmap,23,1) & 8 when 8 then @c180 else [IUWP1_GP_TP] end,
  [IUWP1_SERV_ID] = case substring(@bitmap,23,1) & 16 when 16 then @c181 else [IUWP1_SERV_ID] end,
  [IUWP1_SYN_KEY] = case substring(@bitmap,23,1) & 32 when 32 then @c182 else [IUWP1_SYN_KEY] end,
  [IUWP1_COBROKER] = case substring(@bitmap,23,1) & 64 when 64 then @c183 else [IUWP1_COBROKER] end,
  [IUWP1_PROPOSAL_DT] = case substring(@bitmap,23,1) & 128 when 128 then @c184 else [IUWP1_PROPOSAL_DT] end,
  [IUWP1_PROPOSAL_TM] = case substring(@bitmap,24,1) & 1 when 1 then @c185 else [IUWP1_PROPOSAL_TM] end,
  [IUWP1_ICP_TM] = case substring(@bitmap,24,1) & 2 when 2 then @c186 else [IUWP1_ICP_TM] end,
  [IUWP1_EXP_TM] = case substring(@bitmap,24,1) & 4 when 4 then @c187 else [IUWP1_EXP_TM] end,
  [IUWP1_BILL_FLG] = case substring(@bitmap,24,1) & 8 when 8 then @c188 else [IUWP1_BILL_FLG] end,
  [IUWP1_NO_COPIES] = case substring(@bitmap,24,1) & 16 when 16 then @c189 else [IUWP1_NO_COPIES] end,
  [IUWP1_ENTRY_OPR] = case substring(@bitmap,24,1) & 32 when 32 then @c190 else [IUWP1_ENTRY_OPR] end,
  [IUWP1_ENTRY_DT] = case substring(@bitmap,24,1) & 64 when 64 then @c191 else [IUWP1_ENTRY_DT] end,
  [IUWP1_ENTRY_TM] = case substring(@bitmap,24,1) & 128 when 128 then @c192 else [IUWP1_ENTRY_TM] end,
  [IUWP1_ENTRY_SERV] = case substring(@bitmap,25,1) & 1 when 1 then @c193 else [IUWP1_ENTRY_SERV] end,
  [IUWP1_POST_TM] = case substring(@bitmap,25,1) & 2 when 2 then @c194 else [IUWP1_POST_TM] end,
  [IUWP1_POST_SERV] = case substring(@bitmap,25,1) & 4 when 4 then @c195 else [IUWP1_POST_SERV] end,
  [IUWP1_COLLECT_AGT_REF] = case substring(@bitmap,25,1) & 8 when 8 then @c196 else [IUWP1_COLLECT_AGT_REF] end,
  [IUWP1_MANDT_SERV] = case substring(@bitmap,25,1) & 16 when 16 then @c197 else [IUWP1_MANDT_SERV] end,
  [IUWP1_MANDT_SYN] = case substring(@bitmap,25,1) & 32 when 32 then @c198 else [IUWP1_MANDT_SYN] end,
  [IUWP1_1ST_PAY_MTH] = case substring(@bitmap,25,1) & 64 when 64 then @c199 else [IUWP1_1ST_PAY_MTH] end,
  [IUWP1_2ND_PAY_MTH] = case substring(@bitmap,25,1) & 128 when 128 then @c200 else [IUWP1_2ND_PAY_MTH] end,
  [IUWP1_1ST_DUE_DT] = case substring(@bitmap,26,1) & 1 when 1 then @c201 else [IUWP1_1ST_DUE_DT] end,
  [IUWP1_2ND_DUE_DT] = case substring(@bitmap,26,1) & 2 when 2 then @c202 else [IUWP1_2ND_DUE_DT] end,
  [IUWP1_DR_COUNT] = case substring(@bitmap,26,1) & 4 when 4 then @c203 else [IUWP1_DR_COUNT] end,
  [IUWP1_ENDT_REAS] = case substring(@bitmap,26,1) & 8 when 8 then @c204 else [IUWP1_ENDT_REAS] end,
  [IUWP1_AGT_MVMT_NO] = case substring(@bitmap,26,1) & 16 when 16 then @c205 else [IUWP1_AGT_MVMT_NO] end,
  [IUWP1_CLI_MVMT_NO] = case substring(@bitmap,26,1) & 32 when 32 then @c206 else [IUWP1_CLI_MVMT_NO] end,
  [IUWP1_COLL_STOP] = case substring(@bitmap,26,1) & 64 when 64 then @c207 else [IUWP1_COLL_STOP] end,
  [IUWP1_DELIVERY_MODE] = case substring(@bitmap,26,1) & 128 when 128 then @c208 else [IUWP1_DELIVERY_MODE] end,
  [IUWP1_SURNAME_FR] = case substring(@bitmap,27,1) & 1 when 1 then @c209 else [IUWP1_SURNAME_FR] end,
  [IUWP1_ONLINE_RI] = case substring(@bitmap,27,1) & 2 when 2 then @c210 else [IUWP1_ONLINE_RI] end,
  [IUWP1_ROLLOVER] = case substring(@bitmap,27,1) & 4 when 4 then @c211 else [IUWP1_ROLLOVER] end,
  [IUWP1_DECL_DOC_STATUS] = case substring(@bitmap,27,1) & 8 when 8 then @c212 else [IUWP1_DECL_DOC_STATUS] end,
  [IUWP1_IDV_FLG] = case substring(@bitmap,27,1) & 16 when 16 then @c213 else [IUWP1_IDV_FLG] end,
  [IUWP1_CUM_ORG_SI_AMT_BASE] = case substring(@bitmap,27,1) & 32 when 32 then @c214 else [IUWP1_CUM_ORG_SI_AMT_BASE] end,
  [IUWP1_CUM_SI_BASE] = case substring(@bitmap,27,1) & 64 when 64 then @c215 else [IUWP1_CUM_SI_BASE] end,
  [IUWP1_CLM_INCURRED_BASE] = case substring(@bitmap,27,1) & 128 when 128 then @c216 else [IUWP1_CLM_INCURRED_BASE] end,
  [IUWP1_CLM_OS_BASE] = case substring(@bitmap,28,1) & 1 when 1 then @c217 else [IUWP1_CLM_OS_BASE] end,
  [IUWP1_CLM_PAID_BASE] = case substring(@bitmap,28,1) & 2 when 2 then @c218 else [IUWP1_CLM_PAID_BASE] end,
  [IUWP1_OWN_CLM_INCURRED_BASE] = case substring(@bitmap,28,1) & 4 when 4 then @c219 else [IUWP1_OWN_CLM_INCURRED_BASE] end,
  [IUWP1_OWN_CLM_OS_BASE] = case substring(@bitmap,28,1) & 8 when 8 then @c220 else [IUWP1_OWN_CLM_OS_BASE] end,
  [IUWP1_OWN_CLM_PAID_BASE] = case substring(@bitmap,28,1) & 16 when 16 then @c221 else [IUWP1_OWN_CLM_PAID_BASE] end,
  [IUWP1_RI_RETN_BASE] = case substring(@bitmap,28,1) & 32 when 32 then @c222 else [IUWP1_RI_RETN_BASE] end,
  [IUWP1_INCR_SI_BASE] = case substring(@bitmap,28,1) & 64 when 64 then @c223 else [IUWP1_INCR_SI_BASE] end,
  [IUWP1_ORG_SI_AMT_BASE] = case substring(@bitmap,28,1) & 128 when 128 then @c224 else [IUWP1_ORG_SI_AMT_BASE] end,
  [IUWP1_QUOT_NO] = case substring(@bitmap,29,1) & 1 when 1 then @c225 else [IUWP1_QUOT_NO] end,
  [IUWP1_QUOT_ENDT_NO] = case substring(@bitmap,29,1) & 2 when 2 then @c226 else [IUWP1_QUOT_ENDT_NO] end,
  [IUWP1_QUOT_OPT_NO] = case substring(@bitmap,29,1) & 4 when 4 then @c227 else [IUWP1_QUOT_OPT_NO] end,
  [IUWP1_ITEM_SECT_DEF_FLAG] = case substring(@bitmap,29,1) & 8 when 8 then @c228 else [IUWP1_ITEM_SECT_DEF_FLAG] end,
  [IUWP1_MTN_FLG] = case substring(@bitmap,29,1) & 16 when 16 then @c229 else [IUWP1_MTN_FLG] end,
  [IUWP1_MTN_DAYS] = case substring(@bitmap,29,1) & 32 when 32 then @c230 else [IUWP1_MTN_DAYS] end,
  [GROUP_TYPE] = case substring(@bitmap,29,1) & 64 when 64 then @c231 else [GROUP_TYPE] end,
  [IUWP1_ACTIVE_ITEMS] = case substring(@bitmap,29,1) & 128 when 128 then @c232 else [IUWP1_ACTIVE_ITEMS] end,
  [IUWP1_STL_TYPE] = case substring(@bitmap,30,1) & 1 when 1 then @c233 else [IUWP1_STL_TYPE] end,
  [IUWP1_SB_OPT] = case substring(@bitmap,30,1) & 2 when 2 then @c234 else [IUWP1_SB_OPT] end,
  [IUWP1_PREM_BOOKING_ON] = case substring(@bitmap,30,1) & 4 when 4 then @c235 else [IUWP1_PREM_BOOKING_ON] end,
  [IUWP1_DED_TXT1] = case substring(@bitmap,30,1) & 8 when 8 then @c236 else [IUWP1_DED_TXT1] end,
  [IUWP1_DED_TXT2] = case substring(@bitmap,30,1) & 16 when 16 then @c237 else [IUWP1_DED_TXT2] end,
  [IUWP1_DED_TXT3] = case substring(@bitmap,30,1) & 32 when 32 then @c238 else [IUWP1_DED_TXT3] end,
  [IUWP1_DED_TXT4] = case substring(@bitmap,30,1) & 64 when 64 then @c239 else [IUWP1_DED_TXT4] end,
  [IUWP1_DED_TXT5] = case substring(@bitmap,30,1) & 128 when 128 then @c240 else [IUWP1_DED_TXT5] end,
  [IUWP1_PRTY_EXIST] = case substring(@bitmap,31,1) & 1 when 1 then @c241 else [IUWP1_PRTY_EXIST] end,
  [IUWP1_CREATE_PRTY] = case substring(@bitmap,31,1) & 2 when 2 then @c242 else [IUWP1_CREATE_PRTY] end,
  [IUWP1_CP_MLADR_IM] = case substring(@bitmap,31,1) & 4 when 4 then @c243 else [IUWP1_CP_MLADR_IM] end,
  [IUWFGH_TOTAL_INS_MEMB] = case substring(@bitmap,31,1) & 8 when 8 then @c244 else [IUWFGH_TOTAL_INS_MEMB] end,
  [IUWP1_TRAVEL_FLAG] = case substring(@bitmap,31,1) & 16 when 16 then @c245 else [IUWP1_TRAVEL_FLAG] end,
  [IUWP1_MTN_FRM_DT] = case substring(@bitmap,31,1) & 32 when 32 then @c246 else [IUWP1_MTN_FRM_DT] end,
  [IUWP1_MTN_TO_DT] = case substring(@bitmap,31,1) & 64 when 64 then @c247 else [IUWP1_MTN_TO_DT] end,
  [IUWP1_SUB_PRD_CD] = case substring(@bitmap,31,1) & 128 when 128 then @c248 else [IUWP1_SUB_PRD_CD] end   where [IUWP1_POL_NO] = @pkc1
  and [IUWP1_POL_ENDT_NO] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP1_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP1_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL1A]', @param2=@primarykey_text   End
end 
end 

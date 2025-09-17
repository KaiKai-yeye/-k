#!/bin/bash
# 激活conda环境
source /data01/software/anaconda3/etc/profile.d/conda.sh
conda activate /data01/home/pankaiyan/envs/rna_seq

# 输入输出路径
input_folder_path=/data01/home/pankaiyan/RNAseq/BBMap
output_folder_path=/data01/home/pankaiyan/RNAseq/BBMap_rmdup

# 创建输出目录
mkdir -p ${output_folder_path}

# 日志文件
log_file=/data01/home/pankaiyan/RNAseq/script/dedup_log_$(date +%Y%m%d_%H%M%S).txt

echo "BBMap去重任务开始: $(date)" | tee -a ${log_file}
echo "输入路径: ${input_folder_path}" | tee -a ${log_file}
echo "输出路径: ${output_folder_path}" | tee -a ${log_file}

# 处理双端测序文件
echo "开始处理双端测序文件..." | tee -a ${log_file}

# 设置nullglob选项，使得无匹配时返回空
shopt -s nullglob

# 创建文件数组
r1_files=(${input_folder_path}/*BBMap_1.fq)

# 检查是否找到R1文件
if [[ ${#r1_files[@]} -eq 0 ]]; then
    echo "错误: 在 ${input_folder_path} 中未找到R1文件" | tee -a ${log_file}
    echo "请检查文件命名格式是否正确（应包含_R1或_1标识）" | tee -a ${log_file}
    exit 1
fi
for r1_file in "${r1_files[@]}"; do
        # 获取R1文件名和基础名
        r1_filename=$(basename "$r1_file")
        
        # 构建对应的R2文件名
       r2_file="${r1_file/_BBMap_1.fq/_BBMap_2.fq}"

        # 检查R2文件是否存在
        if [[ -f "$r2_file" ]]; then
            r2_filename=$(basename "$r2_file")
            
       # 获取基础文件名（去掉R1/R2标识和扩展名）
      base_name=${r1_filename%%_BBMap_1.fq}

                  
       echo "处理双端文件: $r1_filename 和 $r2_filename" | tee -a ${log_file}
            
            # BBMap双端去重命令
            clumpify.sh \
                in1="$r1_file" \
                in2="$r2_file" \
                out1="${output_folder_path}/${base_name}_R1_rmdup.fastq.gz" \
                out2="${output_folder_path}/${base_name}_R2_rmdup.fastq.gz" \
                dedupe=t

            
            if [[ $? -eq 0 ]]; then
                echo "成功处理双端文件: $base_name" | tee -a ${log_file}
            else
                echo "处理双端文件失败: $base_name" | tee -a ${log_file}
            fi
        else
            echo "警告: 未找到对应的R2文件: $r2_file" | tee -a ${log_file}
        fi
done

# 恢复nullglob设置
shopt -u nullglob

# 生成统计报告
echo "生成去重统计报告..." | tee -a ${log_file}
echo "=== 去重前后文件大小对比 ===" | tee -a ${log_file}
echo "输入文件:" | tee -a ${log_file}
ls -lh ${input_folder_path}/*.f*q* 2>/dev/null | tee -a ${log_file}
echo "" | tee -a ${log_file}
echo "输出文件:" | tee -a ${log_file}
ls -lh ${output_folder_path}/*.f*q* 2>/dev/null | tee -a ${log_file}

# 统计reads数量
echo "" | tee -a ${log_file}
echo "=== Reads数量统计 ===" | tee -a ${log_file}
for file in ${output_folder_path}/*.fastq.gz; do
    if [[ -f "$file" ]]; then
        filename=$(basename "$file")
        reads_count=$(zcat "$file" | wc -l)
        reads_num=$((reads_count / 4))
        echo "$filename: $reads_num reads" | tee -a ${log_file}
    fi
done

echo "BBMap去重任务完成: $(date)" | tee -a ${log_file}
echo "结果保存在: ${output_folder_path}" | tee -a ${log_file}
echo "日志文件: ${log_file}"


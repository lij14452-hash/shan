// api/chat-stream.js
const axios = require('axios');
const { PassThrough } = require('stream');

module.exports = async (req, res) => {
  // 1. 设置跨域头，允许你的 Flutter 应用访问
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');

  if (req.method === 'OPTIONS') {
    return res.status(200).end();
  }

  // 2. 仅允许 POST 请求
  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method Not Allowed' });
  }

  try {
    const { prompt, systemPrompt, model } = req.body;

    // 3. 设置响应头，支持流式输出
    res.setHeader('Content-Type', 'text/event-stream');
    res.setHeader('Cache-Control', 'no-cache');
    res.setHeader('Connection', 'keep-alive');

    // 4. 调用 DeepSeek API，开启流式输出
    const response = await axios.post(
      'https://api.deepseek.com/chat/completions',
      {
        model: model || "deepseek-chat",
        messages: [
          { role: "system", content: systemPrompt || "你是一个文青助手，擅长在雨天写治愈金句。" },
          { role: "user", content: prompt }
        ],
        stream: true
      },
      {
        headers: {
          'Authorization': `Bearer ${process.env.DEEPSEEK_API_KEY}`, // 环境变量
          'Content-Type': 'application/json'
        },
        responseType: 'stream'
      }
    );

    // 5. 处理流式响应
    response.data.on('data', (chunk) => {
      try {
        const chunkStr = chunk.toString();
        const lines = chunkStr.split('\n');
        
        for (const line of lines) {
          if (line.startsWith('data: ')) {
            const dataStr = line.slice(6);
            if (dataStr === '[DONE]') {
              res.write('data: [DONE]\n\n');
              res.end();
              return;
            }
            
            try {
              const data = JSON.parse(dataStr);
              res.write(`data: ${JSON.stringify(data)}\n\n`);
            } catch (e) {
              console.error('Error parsing stream data:', e);
            }
          }
        }
      } catch (e) {
        console.error('Error processing stream chunk:', e);
      }
    });

    response.data.on('end', () => {
      res.end();
    });

    response.data.on('error', (error) => {
      console.error('Stream error:', error);
      res.status(500).json({ error: error.message });
    });

  } catch (error) {
    console.error('Error calling DeepSeek API:', error);
    res.status(500).json({ error: error.message });
  }
};

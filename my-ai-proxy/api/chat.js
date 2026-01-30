// api/chat.js
const axios = require('axios');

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

    // 3. 调用 DeepSeek API
    const response = await axios.post('https://api.deepseek.com/chat/completions', {
      model: model || "deepseek-chat",
      messages: [
        { role: "system", content: systemPrompt || "你是一个文青助手，擅长在雨天写治愈金句。" },
        { role: "user", content: prompt }
      ]
    }, {
      headers: {
        'Authorization': `Bearer ${process.env.DEEPSEEK_API_KEY}`, // 环境变量
        'Content-Type': 'application/json'
      }
    });

    res.status(200).json(response.data);
  } catch (error) {
    console.error('Error calling DeepSeek API:', error);
    res.status(500).json({ error: error.message });
  }
};
